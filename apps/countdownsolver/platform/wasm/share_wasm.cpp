// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/share_device.hpp"

#include <emscripten/val.h>

namespace countdown::platform {
namespace {

// The browser's share sheet (navigator.share) where it has one, else the clipboard
// (navigator.clipboard). Only the text goes: a page cannot hand a file from this program's memory
// to the share sheet without a Blob round trip that is not worth the weight here.
class WebShareDevice final : public ShareDevice {
public:
    [[nodiscard]] bool uses_share_sheet() const override {
        return !emscripten::val::global("navigator")["share"].isUndefined();
    }

    void share(const QString& text, const QString& /*image_path*/) override {
        const emscripten::val navigator = emscripten::val::global("navigator");
        if (uses_share_sheet()) {
            emscripten::val options = emscripten::val::object();
            options.set("text", text.toStdString());
            navigator.call<emscripten::val>("share", options);
            return;
        }
        const emscripten::val clipboard = navigator["clipboard"];
        if (!clipboard.isUndefined()) {
            clipboard.call<emscripten::val>("writeText", text.toStdString());
        }
    }
};

}  // namespace

std::unique_ptr<ShareDevice> make_share_device() {
    return std::make_unique<WebShareDevice>();
}

}  // namespace countdown::platform
