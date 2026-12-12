// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/share_device.hpp"

#include <QClipboard>
#include <QGuiApplication>
#include <QImage>
#include <QMimeData>

namespace countdown::platform {
namespace {

// Windows, macOS and Linux: the result goes on the clipboard, as text and as an image, for the
// player to paste where they like. (Shared by the three because it is the same Qt call on each.)
class ClipboardShareDevice final : public ShareDevice {
public:
    void share(const QString& text, const QString& image_path) override {
        QClipboard* clipboard = QGuiApplication::clipboard();
        if (clipboard == nullptr) {
            return;
        }
        auto* data = new QMimeData;  // the clipboard takes ownership
        data->setText(text);
        if (!image_path.isEmpty()) {
            const QImage image(image_path);
            if (!image.isNull()) {
                data->setImageData(image);
            }
        }
        clipboard->setMimeData(data);
    }
};

}  // namespace

std::unique_ptr<ShareDevice> make_share_device() {
    return std::make_unique<ClipboardShareDevice>();
}

}  // namespace countdown::platform
