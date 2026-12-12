// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>

#include <memory>

namespace countdown::platform {

// Offers text, and an image of it, for the player to send somewhere. One implementation per
// platform, chosen by CMake (see platform/<os>/ and platform/desktop/).
class ShareDevice {
public:
    ShareDevice() = default;
    ShareDevice(const ShareDevice&) = delete;
    ShareDevice& operator=(const ShareDevice&) = delete;
    ShareDevice(ShareDevice&&) = delete;
    ShareDevice& operator=(ShareDevice&&) = delete;
    virtual ~ShareDevice() = default;

    // True where `share` opens the system's share sheet; false where it puts the result on the
    // clipboard, which is what the button then says.
    [[nodiscard]] virtual bool uses_share_sheet() const { return false; }

    // `image_path` is a PNG file of the same content as `text` (empty if there is none). Where the
    // platform can take only one of the two to its share sheet, it takes the text and says so in
    // docs/architecture.md.
    virtual void share(const QString& text, const QString& image_path) = 0;
};

[[nodiscard]] std::unique_ptr<ShareDevice> make_share_device();

}  // namespace countdown::platform
