// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "developer_test.hpp"

#include "developer/developer_model.hpp"

#include <countdown/profiling/control.hpp>
#include <countdown/profiling/zones.hpp>

#include <QSettings>
#include <QSignalSpy>
#include <QTest>

#include <chrono>

using countdown::app::DeveloperModel;
using countdown::app::Profiler;
using countdown::app::start_profiler_at_launch;

namespace {

struct FakeProfiler {
    bool available = true;
    bool started = false;
    bool connected = false;
    int starts = 0;
    int listens = 0;
    std::chrono::milliseconds waited{0};
    QStringList addresses{QStringLiteral("192.168.1.78")};

    Profiler hooks() {
        return {.available = [this] { return available; },
                .start =
                    [this] {
                        started = true;
                        ++starts;
                    },
                .started = [this] { return started; },
                .connected = [this] { return connected; },
                .wait_for_connection =
                    [this](std::chrono::milliseconds timeout) {
                        waited = timeout;
                        return connected;
                    },
                .listen_again = [this] { ++listens; },
                .addresses = [this] { return addresses; }};
    }
};

}  // namespace

void DeveloperTest::initTestCase() {
    QVERIFY(store_dir_.isValid());
    QCoreApplication::setOrganizationName(QStringLiteral("CountdownSolverTests"));
    QCoreApplication::setApplicationName(QStringLiteral("countdownsolver_tests"));
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, store_dir_.path());
}

void DeveloperTest::cleanupTestCase() {
    QSettings::setDefaultFormat(QSettings::NativeFormat);
}

void DeveloperTest::init() {
    QSettings settings;
    settings.clear();
}

void DeveloperTest::profilingIsOffUntilChosen() {
    FakeProfiler profiler;
    start_profiler_at_launch(profiler.hooks());
    QCOMPARE(profiler.starts, 0);
    const DeveloperModel model(profiler.hooks());
    QVERIFY(model.profilingAvailable());
    QVERIFY(!model.profilingOn());
    QVERIFY(!model.waitNextLaunch());
    QCOMPARE(model.profilingStatus(), QStringLiteral("off"));
    QVERIFY(model.addresses().isEmpty());
}

void DeveloperTest::turningItOnStartsItNowAndAtTheNextStart() {
    FakeProfiler profiler;
    DeveloperModel model(profiler.hooks());
    QSignalSpy changes(&model, &DeveloperModel::changed);
    model.setProfilingOn(true);
    QCOMPARE(profiler.starts, 1);
    QCOMPARE(changes.count(), 1);
    QCOMPARE(model.profilingStatus(), QStringLiteral("listening"));
    QCOMPARE(model.addresses(), profiler.addresses);
    profiler.connected = true;
    QCOMPARE(model.profilingStatus(), QStringLiteral("connected"));

    FakeProfiler later;
    start_profiler_at_launch(later.hooks());
    QCOMPARE(later.starts, 1);
    QCOMPARE(later.waited.count(), 0);
}

void DeveloperTest::turningItOffTakesEffectAtTheNextStart() {
    FakeProfiler profiler;
    DeveloperModel model(profiler.hooks());
    model.setProfilingOn(true);
    model.setProfilingOn(false);
    QCOMPARE(model.profilingStatus(), QStringLiteral("stopping"));
    QVERIFY(!QSettings().contains(QStringLiteral("developer/profiling")));

    FakeProfiler later;
    start_profiler_at_launch(later.hooks());
    QCOMPARE(later.starts, 0);
}

void DeveloperTest::theWaitIsForOneStart() {
    FakeProfiler profiler;
    DeveloperModel model(profiler.hooks());
    model.setWaitNextLaunch(true);
    QVERIFY(model.waitNextLaunch());
    QCOMPARE(profiler.starts, 0);

    FakeProfiler next;
    start_profiler_at_launch(next.hooks());
    QCOMPARE(next.starts, 1);
    QCOMPARE(next.waited, std::chrono::milliseconds(countdown::app::kLaunchWait));
    QVERIFY(!model.waitNextLaunch());

    FakeProfiler after;
    start_profiler_at_launch(after.hooks());
    QCOMPARE(after.starts, 0);
}

void DeveloperTest::comingBackOpensThePortAgain() {
    FakeProfiler profiler;
    DeveloperModel model(profiler.hooks());
    model.cameBack();
    QCOMPARE(profiler.listens, 0);
    model.setProfilingOn(true);
    model.cameBack();
    QCOMPARE(profiler.listens, 1);
}

void DeveloperTest::refreshReportsOnlyChanges() {
    FakeProfiler profiler;
    DeveloperModel model(profiler.hooks());
    model.setProfilingOn(true);
    model.refresh();
    QSignalSpy changes(&model, &DeveloperModel::changed);
    model.refresh();
    QCOMPARE(changes.count(), 0);
    profiler.connected = true;
    model.refresh();
    QCOMPARE(changes.count(), 1);
    profiler.addresses.clear();
    model.refresh();
    QCOMPARE(changes.count(), 2);
}

void DeveloperTest::aBuildWithoutTheProfilerHasNothingToSwitch() {
    FakeProfiler profiler;
    profiler.available = false;
    DeveloperModel model(profiler.hooks());
    model.setProfilingOn(true);
    model.setWaitNextLaunch(true);
    QVERIFY(!model.profilingOn());
    QVERIFY(!model.waitNextLaunch());
    start_profiler_at_launch(profiler.hooks());
    QCOMPARE(profiler.starts, 0);
}

// Calls profiling::start() only in a build without Tracy, where it does nothing. With Tracy it
// would open a port on the machine that runs the tests.
void DeveloperTest::theProgramsOwnProfilerIsNotRunning() {
    const DeveloperModel model(countdown::app::program_profiler());
    QCOMPARE(model.profilingAvailable(), countdown::profiling::available());
    QCOMPARE(model.profilingStatus(), QStringLiteral("off"));
    if (!countdown::profiling::available()) {
        countdown::profiling::start();
    }
    countdown::profiling::listen_again();
    QVERIFY(!countdown::profiling::connected());
    QVERIFY(!countdown::profiling::wait_for_connection(std::chrono::seconds{30}));
    // The macros are safe while the profiler is off.
    COUNTDOWN_PROFILE_ZONE("test: zone");
    COUNTDOWN_PROFILE_FRAME();
    COUNTDOWN_PROFILE_PLOT("test: plot", 1.0);
    COUNTDOWN_PROFILE_MESSAGE("test: message");
    QVERIFY(!countdown::profiling::started());
}
