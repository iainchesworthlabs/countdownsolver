// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include "feedback/clip_file.hpp"

#include <QProcess>
#include <QStandardPaths>

namespace countdown::platform {
namespace {

// Linux has no sound API that is always there without another library to build
// against and depend on, so this hands each clip to the desktop's own command
// line player: PulseAudio's, PipeWire's or ALSA's, whichever is installed. With
// none of them the app is silent.
class LinuxFeedbackDevice final : public FeedbackDevice {
public:
    LinuxFeedbackDevice() {
        for (const char* name : {"paplay", "pw-play", "aplay"}) {
            player_ = QStandardPaths::findExecutable(QLatin1String(name));
            if (!player_.isEmpty()) {
                break;
            }
        }
    }

    void play(const QString& clip) override {
        if (player_.isEmpty()) {
            return;
        }
        const QString file = countdown::app::clip_file(clip);
        if (!file.isEmpty()) {
            QProcess::startDetached(player_, {file});
        }
    }

private:
    QString player_;
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<LinuxFeedbackDevice>();
}

}  // namespace countdown::platform
