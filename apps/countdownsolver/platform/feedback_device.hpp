// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>
#include <QStringList>

#include <memory>

namespace countdown::platform {

// The vibrations of DESIGN_SPEC.md section 6.
enum class Haptic { kLight, kMedium, kHeavy, kDoubleLight, kSuccess };

// The speaker and the vibration motor. There is one implementation per
// platform, in platform/<os>/, and CMake compiles only the target's. Both
// calls are fire and forget: a device that cannot do something does nothing.
class FeedbackDevice {
public:
    FeedbackDevice() = default;
    FeedbackDevice(const FeedbackDevice&) = delete;
    FeedbackDevice& operator=(const FeedbackDevice&) = delete;
    FeedbackDevice(FeedbackDevice&&) = delete;
    FeedbackDevice& operator=(FeedbackDevice&&) = delete;
    virtual ~FeedbackDevice() = default;

    // True where there is something to vibrate; Settings hides the switch
    // where there is not.
    [[nodiscard]] virtual bool can_vibrate() const { return false; }
    virtual void vibrate(Haptic /*haptic*/) {}

    // Gets `clips` ready, for a platform that has to load a sound before it
    // can play it.
    virtual void prepare(const QStringList& /*clips*/) {}
    // Plays a WAV file bundled as a Qt resource (":/sounds/pick.wav").
    virtual void play(const QString& clip) = 0;
};

[[nodiscard]] std::unique_ptr<FeedbackDevice> make_feedback_device();

}  // namespace countdown::platform
