// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "feedback/feedback_controller.hpp"

#include "preferences.hpp"

#include <algorithm>
#include <utility>

namespace countdown::app {
namespace {

using platform::Haptic;

constexpr int kTickSeconds = 10;
// Only the last few ticks are felt as well as heard.
constexpr int kFeltTickSeconds = 5;
constexpr int kStepClips = 6;

[[nodiscard]] QString clip(const QString& name) {
    return QStringLiteral(":/sounds/%1.wav").arg(name);
}

[[nodiscard]] QString numbered_clip(const char* name, int number) {
    return clip(QStringLiteral("%1_%2").arg(QLatin1String(name)).arg(number));
}

}  // namespace

std::optional<Cue> cue_for(const QString& event, int level) {
    if (event == QLatin1String("pick")) {
        return Cue{clip(QStringLiteral("pick")), Haptic::kLight};
    }
    if (event == QLatin1String("combine")) {
        return Cue{clip(QStringLiteral("combine")), Haptic::kMedium};
    }
    if (event == QLatin1String("reject")) {
        return Cue{clip(QStringLiteral("reject")), Haptic::kDoubleLight};
    }
    if (event == QLatin1String("tick")) {
        if (level < 1 || level > kTickSeconds) {
            return std::nullopt;
        }
        return Cue{numbered_clip("tick", level),
                   level <= kFeltTickSeconds ? std::optional{Haptic::kLight} : std::nullopt};
    }
    if (event == QLatin1String("timeUp")) {
        return Cue{clip(QStringLiteral("time_up")), Haptic::kHeavy};
    }
    if (event == QLatin1String("step")) {
        return Cue{numbered_clip("step", std::clamp(level, 0, kStepClips - 1) + 1), Haptic::kLight};
    }
    if (event == QLatin1String("exact")) {
        return Cue{clip(QStringLiteral("exact")), Haptic::kSuccess};
    }
    return std::nullopt;
}

QStringList all_clips() {
    QStringList clips;
    for (const char* name : {"pick", "combine", "reject", "time_up", "exact"}) {
        clips << clip(QLatin1String(name));
    }
    for (int second = 1; second <= kTickSeconds; ++second) {
        clips << numbered_clip("tick", second);
    }
    for (int step = 1; step <= kStepClips; ++step) {
        clips << numbered_clip("step", step);
    }
    return clips;
}

FeedbackController::FeedbackController(const Preferences& preferences,
                                       std::unique_ptr<platform::FeedbackDevice> device,
                                       QObject* parent)
    : QObject(parent), preferences_(preferences), device_(std::move(device)) {
    connect(&preferences_, &Preferences::soundEnabledChanged, this,
            &FeedbackController::prepare_if_audible);
    prepare_if_audible();
}

void FeedbackController::play(const QString& event, int level) {
    const std::optional<Cue> cue = cue_for(event, level);
    if (!cue) {
        return;
    }
    if (preferences_.soundEnabled()) {
        device_->play(cue->clip);
    }
    if (preferences_.hapticsEnabled() && cue->haptic) {
        device_->vibrate(*cue->haptic);
    }
}

void FeedbackController::prepare_if_audible() {
    if (preferences_.soundEnabled()) {
        device_->prepare(all_clips());
    }
}

}  // namespace countdown::app
