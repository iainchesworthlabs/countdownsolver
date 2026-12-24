// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "developer/frame_profiler.hpp"

#include <countdown/profiling/zones.hpp>

#include <QObject>
#include <QQuickWindow>

#include <chrono>
#include <memory>

namespace countdown::app {
namespace {

// When the steps of the frame that is being made began, in milliseconds. Only the thread that
// renders touches it.
struct FrameSteps {
    double sync_began = 0;
    double render_began = 0;
};

[[nodiscard]] double now_ms() {
    return std::chrono::duration<double, std::milli>(
               std::chrono::steady_clock::now().time_since_epoch())
        .count();
}

}  // namespace

void profile_frames(QQuickWindow& window) {
    const auto steps = std::make_shared<FrameSteps>();
    // Direct: the signals come from the thread that renders, and the times are of that thread.
    QObject::connect(
        &window, &QQuickWindow::beforeSynchronizing, &window,
        [steps] { steps->sync_began = now_ms(); }, Qt::DirectConnection);
    QObject::connect(
        &window, &QQuickWindow::afterSynchronizing, &window,
        [steps] { COUNTDOWN_PROFILE_PLOT("render: sync ms", now_ms() - steps->sync_began); },
        Qt::DirectConnection);
    QObject::connect(
        &window, &QQuickWindow::beforeRendering, &window,
        [steps] { steps->render_began = now_ms(); }, Qt::DirectConnection);
    QObject::connect(
        &window, &QQuickWindow::afterRendering, &window,
        [steps] { COUNTDOWN_PROFILE_PLOT("render: render ms", now_ms() - steps->render_began); },
        Qt::DirectConnection);
    QObject::connect(
        &window, &QQuickWindow::frameSwapped, &window, [] { COUNTDOWN_PROFILE_FRAME(); },
        Qt::DirectConnection);
}

}  // namespace countdown::app
