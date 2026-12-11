// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include "platform/feedback_device.hpp"

#include <QObject>
#include <QString>
#include <QStringList>

#include <memory>
#include <optional>

namespace countdown::app {

class Preferences;

// What one event sounds and feels like.
struct Cue {
    QString clip;  // A bundled resource, ":/sounds/....wav".
    std::optional<platform::Haptic> haptic;
};

// The table in DESIGN_SPEC.md section 6. `level` is the seconds left for
// "tick" and the zero-based step for "step"; the other events ignore it.
// Empty for a name that is not an event.
[[nodiscard]] std::optional<Cue> cue_for(const QString& event, int level);

// Every clip any event can play.
[[nodiscard]] QStringList all_clips();

// Plays events on the device, each half only if its setting is on. Exposed to
// QML as the `feedbackPlayer` context property; QML calls it through the
// Feedback singleton.
class FeedbackController : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool hapticsAvailable READ hapticsAvailable CONSTANT)

public:
    // `preferences` must outlive this.
    FeedbackController(const Preferences& preferences,
                       std::unique_ptr<platform::FeedbackDevice> device, QObject* parent = nullptr);

    [[nodiscard]] bool hapticsAvailable() const { return device_->can_vibrate(); }

    Q_INVOKABLE void play(const QString& event, int level = 0);

private:
    void prepare_if_audible();

    const Preferences& preferences_;
    std::unique_ptr<platform::FeedbackDevice> device_;
};

}  // namespace countdown::app
