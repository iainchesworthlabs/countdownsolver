// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include <QByteArray>
#include <QFile>

#include <emscripten/val.h>

#include <string>

namespace countdown::platform {
namespace {

// An HTML audio element per sound, fed the clip as a data: URL (which the
// page's content security policy allows for media). Browsers only play audio
// after the person has touched the page, and every sound here follows a touch.
class WebFeedbackDevice final : public FeedbackDevice {
public:
    void play(const QString& clip) override {
        QFile file(clip);
        if (!file.open(QIODevice::ReadOnly)) {
            return;
        }
        const std::string url = "data:audio/wav;base64," + file.readAll().toBase64().toStdString();
        const emscripten::val audio = emscripten::val::global("Audio").new_(url);
        audio.call<emscripten::val>("play");
    }
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<WebFeedbackDevice>();
}

}  // namespace countdown::platform
