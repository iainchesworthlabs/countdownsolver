// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "feedback_test.hpp"

#include "feedback/clip_file.hpp"
#include "feedback/feedback_controller.hpp"
#include "preferences.hpp"

#include <QCoreApplication>
#include <QFile>
#include <QList>
#include <QSettings>
#include <QStandardPaths>
#include <QTest>

#include <memory>

using countdown::app::cue_for;
using countdown::app::FeedbackController;
using countdown::app::Preferences;
using countdown::platform::Haptic;

namespace {

struct Record {
    QStringList played;
    QList<Haptic> felt;
    int prepared = 0;
};

class RecordingDevice final : public countdown::platform::FeedbackDevice {
public:
    explicit RecordingDevice(Record& record) : record_(record) {}

    [[nodiscard]] bool can_vibrate() const override { return true; }
    void vibrate(Haptic haptic) override { record_.felt << haptic; }
    void prepare(const QStringList& clips) override {
        record_.prepared += static_cast<int>(clips.size());
    }
    void play(const QString& clip) override { record_.played << clip; }

private:
    Record& record_;
};

}  // namespace

void FeedbackTest::initTestCase() {
    QVERIFY(store_dir_.isValid());
    QCoreApplication::setOrganizationName(QStringLiteral("CountdownSolverTests"));
    QCoreApplication::setApplicationName(QStringLiteral("feedback_test"));
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, store_dir_.path());
    // Keeps clipFileWritesTheBundledSound out of the real cache directory.
    QStandardPaths::setTestModeEnabled(true);
}

void FeedbackTest::cleanupTestCase() {
    QStandardPaths::setTestModeEnabled(false);
    QSettings::setDefaultFormat(QSettings::NativeFormat);
    QCoreApplication::setOrganizationName(QString());
    QCoreApplication::setApplicationName(QString());
}

void FeedbackTest::init() {
    QSettings settings;
    settings.clear();
    settings.sync();
}

void FeedbackTest::eventsMapToTheDesignTable_data() {
    QTest::addColumn<QString>("event");
    QTest::addColumn<int>("level");
    QTest::addColumn<QString>("clip");
    QTest::addColumn<int>("haptic");  // -1 for none

    const auto row = [](const char* tag, const char* event, int level, const char* clip,
                        int haptic) {
        QTest::newRow(tag) << QString::fromLatin1(event) << level << QString::fromLatin1(clip)
                           << haptic;
    };
    const auto of = [](Haptic haptic) { return static_cast<int>(haptic); };

    row("pick", "pick", 0, ":/sounds/pick.wav", of(Haptic::kLight));
    row("combine", "combine", 0, ":/sounds/combine.wav", of(Haptic::kMedium));
    row("reject", "reject", 0, ":/sounds/reject.wav", of(Haptic::kDoubleLight));
    row("tick at ten", "tick", 10, ":/sounds/tick_10.wav", -1);
    row("tick at six", "tick", 6, ":/sounds/tick_6.wav", -1);
    row("tick at five", "tick", 5, ":/sounds/tick_5.wav", of(Haptic::kLight));
    row("tick at one", "tick", 1, ":/sounds/tick_1.wav", of(Haptic::kLight));
    row("time up", "timeUp", 0, ":/sounds/time_up.wav", of(Haptic::kHeavy));
    row("first step", "step", 0, ":/sounds/step_1.wav", of(Haptic::kLight));
    row("sixth step", "step", 5, ":/sounds/step_6.wav", of(Haptic::kLight));
    row("a step past the last clip", "step", 40, ":/sounds/step_6.wav", of(Haptic::kLight));
    row("exact", "exact", 0, ":/sounds/exact.wav", of(Haptic::kSuccess));
}

void FeedbackTest::eventsMapToTheDesignTable() {
    QFETCH(QString, event);
    QFETCH(int, level);
    QFETCH(QString, clip);
    QFETCH(int, haptic);

    const auto cue = cue_for(event, level);
    QVERIFY(cue.has_value());
    QCOMPARE(cue->clip, clip);
    QCOMPARE(cue->haptic ? static_cast<int>(*cue->haptic) : -1, haptic);
}

void FeedbackTest::unknownEventsPlayNothing() {
    QVERIFY(!cue_for(QStringLiteral("fanfare"), 0).has_value());
    QVERIFY(!cue_for(QString(), 0).has_value());
    // There is no tick outside the last ten seconds.
    QVERIFY(!cue_for(QStringLiteral("tick"), 11).has_value());
    QVERIFY(!cue_for(QStringLiteral("tick"), 0).has_value());

    Record record;
    Preferences preferences;
    preferences.setSoundEnabled(true);
    FeedbackController controller(preferences, std::make_unique<RecordingDevice>(record));
    controller.play(QStringLiteral("fanfare"));
    QVERIFY(record.played.isEmpty());
    QVERIFY(record.felt.isEmpty());
}

void FeedbackTest::everyClipIsBundled() {
    const QStringList clips = countdown::app::all_clips();
    QCOMPARE(clips.size(), 21);
    for (const QString& clip : clips) {
        QFile file(clip);
        QVERIFY2(file.open(QIODevice::ReadOnly), qPrintable(clip));
        QCOMPARE(file.read(4), QByteArray("RIFF"));
    }
}

void FeedbackTest::byDefaultOnlyHapticsPlay() {
    Record record;
    const Preferences preferences;
    FeedbackController controller(preferences, std::make_unique<RecordingDevice>(record));
    QVERIFY(controller.hapticsAvailable());

    controller.play(QStringLiteral("pick"));

    QVERIFY(record.played.isEmpty());
    QCOMPARE(record.felt, QList<Haptic>{Haptic::kLight});
    QCOMPARE(record.prepared, 0);
}

void FeedbackTest::eachSettingGatesItsOwnHalf() {
    Record record;
    Preferences preferences;
    FeedbackController controller(preferences, std::make_unique<RecordingDevice>(record));

    preferences.setSoundEnabled(true);
    preferences.setHapticsEnabled(false);
    controller.play(QStringLiteral("exact"));
    QCOMPARE(record.played, QStringList{QStringLiteral(":/sounds/exact.wav")});
    QVERIFY(record.felt.isEmpty());

    record.played.clear();
    preferences.setSoundEnabled(false);
    controller.play(QStringLiteral("exact"));
    QVERIFY(record.played.isEmpty());
    QVERIFY(record.felt.isEmpty());

    preferences.setHapticsEnabled(true);
    controller.play(QStringLiteral("exact"));
    QVERIFY(record.played.isEmpty());
    QCOMPARE(record.felt, QList<Haptic>{Haptic::kSuccess});
}

void FeedbackTest::clipsArePreparedOnceSoundIsOn() {
    const int clips = static_cast<int>(countdown::app::all_clips().size());

    Record record;
    Preferences preferences;
    const FeedbackController controller(preferences, std::make_unique<RecordingDevice>(record));
    QCOMPARE(record.prepared, 0);
    preferences.setSoundEnabled(true);
    QCOMPARE(record.prepared, clips);

    // Already on at start-up.
    Record again;
    const FeedbackController restarted(preferences, std::make_unique<RecordingDevice>(again));
    QCOMPARE(again.prepared, clips);
}

void FeedbackTest::onlyTheLastFiveTicksAreFelt() {
    Record record;
    Preferences preferences;
    preferences.setSoundEnabled(true);
    FeedbackController controller(preferences, std::make_unique<RecordingDevice>(record));

    for (int second = 10; second >= 1; --second) {
        controller.play(QStringLiteral("tick"), second);
    }

    QCOMPARE(record.played.size(), 10);
    QCOMPARE(record.felt.size(), 5);
}

void FeedbackTest::clipFileWritesTheBundledSound() {
    const QString resource = QStringLiteral(":/sounds/pick.wav");
    QFile bundled(resource);
    QVERIFY(bundled.open(QIODevice::ReadOnly));
    const QByteArray data = bundled.readAll();

    const QString path = countdown::app::clip_file(resource);
    QVERIFY(!path.isEmpty());
    const auto contents = [&path] {
        QFile file(path);
        return file.open(QIODevice::ReadOnly) ? file.readAll() : QByteArray();
    };
    QCOMPARE(contents(), data);

    // A stale copy, from an older version of the app, is replaced.
    {
        QFile stale(path);
        QVERIFY(stale.open(QIODevice::WriteOnly | QIODevice::Truncate));
        stale.write("old");
    }
    QCOMPARE(countdown::app::clip_file(resource), path);
    QCOMPARE(contents(), data);

    QVERIFY(countdown::app::clip_file(QStringLiteral(":/sounds/missing.wav")).isEmpty());
    QVERIFY(QFile::remove(path));
}
