// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "developer/developer_model.hpp"

#include "developer/device_addresses.hpp"

#include <countdown/profiling/control.hpp>

#include <QSettings>

#include <utility>

namespace countdown::app {
namespace {

constexpr auto kProfilingKey = "developer/profiling";
constexpr auto kWaitKey = "developer/waitNextLaunch";

[[nodiscard]] bool stored(const char* key) {
    return QSettings().value(QLatin1String(key), false).toBool();
}

// Off is the default, so it is kept as no value at all.
void store(const char* key, bool on) {
    QSettings settings;
    if (on) {
        settings.setValue(QLatin1String(key), true);
    } else {
        settings.remove(QLatin1String(key));
    }
}

}  // namespace

Profiler program_profiler() {
    return {.available = &profiling::available,
            .start = &profiling::start,
            .started = &profiling::started,
            .connected = &profiling::connected,
            .wait_for_connection = &profiling::wait_for_connection,
            .listen_again = &profiling::listen_again,
            .addresses = &device_addresses};
}

void start_profiler_at_launch(const Profiler& profiler) {
    if (!profiler.available()) {
        return;
    }
    const bool wait = stored(kWaitKey);
    if (wait) {
        store(kWaitKey, false);
        // Written now: an app that iOS ends during the wait must not wait at every later start.
        QSettings().sync();
    }
    if (!wait && !stored(kProfilingKey)) {
        return;
    }
    profiler.start();
    if (wait) {
        profiler.wait_for_connection(kLaunchWait);
    }
}

DeveloperModel::DeveloperModel(Profiler profiler, QObject* parent)
    : QObject(parent), profiler_(std::move(profiler)) {}

bool DeveloperModel::profilingAvailable() const {
    return profiler_.available();
}

bool DeveloperModel::profilingOn() const {
    return profilingAvailable() && stored(kProfilingKey);
}

void DeveloperModel::setProfilingOn(bool on) {
    if (!profilingAvailable() || on == profilingOn()) {
        return;
    }
    store(kProfilingKey, on);
    if (on) {
        profiler_.start();
    }
    emit changed();
}

QString DeveloperModel::profilingStatus() const {
    if (!profiler_.started()) {
        return QStringLiteral("off");
    }
    if (!profilingOn()) {
        return QStringLiteral("stopping");
    }
    return profiler_.connected() ? QStringLiteral("connected") : QStringLiteral("listening");
}

QStringList DeveloperModel::addresses() const {
    return profiler_.started() ? profiler_.addresses() : QStringList();
}

bool DeveloperModel::waitNextLaunch() const {
    return profilingAvailable() && stored(kWaitKey);
}

void DeveloperModel::setWaitNextLaunch(bool on) {
    if (!profilingAvailable() || on == waitNextLaunch()) {
        return;
    }
    store(kWaitKey, on);
    emit changed();
}

int DeveloperModel::launchWaitSeconds() const noexcept {
    return static_cast<int>(kLaunchWait.count());
}

void DeveloperModel::refresh() {
    const QString status = profilingStatus();
    const QStringList found = addresses();
    if (status != seen_status_ || found != seen_addresses_) {
        seen_status_ = status;
        seen_addresses_ = found;
        emit changed();
    }
}

void DeveloperModel::cameBack() {
    if (profiler_.started()) {
        profiler_.listen_again();
    }
}

}  // namespace countdown::app
