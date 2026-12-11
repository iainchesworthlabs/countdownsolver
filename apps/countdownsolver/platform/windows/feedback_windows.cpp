// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include <QByteArray>
#include <QFile>
#include <QHash>

#include <windows.h>

#include <mmsystem.h>

namespace countdown::platform {
namespace {

// PlaySound from winmm: part of Windows, and enough for clips this short. It
// plays one at a time, so a new sound cuts off the one before.
class WindowsFeedbackDevice final : public FeedbackDevice {
public:
    WindowsFeedbackDevice() = default;
    WindowsFeedbackDevice(const WindowsFeedbackDevice&) = delete;
    WindowsFeedbackDevice& operator=(const WindowsFeedbackDevice&) = delete;
    WindowsFeedbackDevice(WindowsFeedbackDevice&&) = delete;
    WindowsFeedbackDevice& operator=(WindowsFeedbackDevice&&) = delete;
    // Stops whatever is still playing from memory this object owns.
    ~WindowsFeedbackDevice() override { PlaySoundW(nullptr, nullptr, 0); }

    void play(const QString& clip) override {
        auto found = clips_.constFind(clip);
        if (found == clips_.constEnd()) {
            QFile file(clip);
            if (!file.open(QIODevice::ReadOnly)) {
                return;
            }
            found = clips_.insert(clip, file.readAll());
        }
        // SND_ASYNC reads the buffer after this returns, so it stays in clips_.
        PlaySoundW(reinterpret_cast<LPCWSTR>(found->constData()), nullptr,
                   SND_MEMORY | SND_ASYNC | SND_NODEFAULT);
    }

private:
    // Moving a QByteArray inside the hash keeps its data where it is.
    QHash<QString, QByteArray> clips_;
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<WindowsFeedbackDevice>();
}

}  // namespace countdown::platform
