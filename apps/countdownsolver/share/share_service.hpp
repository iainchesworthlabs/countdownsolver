// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include "platform/share_device.hpp"

#include <QObject>
#include <QString>

#include <memory>

namespace countdown::app {

// Offers a result (text and an image of it) through the platform's share sheet or, where there
// is none, the clipboard. Installed as the context property `shareService`.
class ShareService : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool usesShareSheet READ usesShareSheet CONSTANT)

public:
    explicit ShareService(std::unique_ptr<platform::ShareDevice> device, QObject* parent = nullptr);
    ~ShareService() override;

    [[nodiscard]] bool usesShareSheet() const;

    // Where the screen should save the image it renders before calling share(): a PNG in the
    // temporary folder, replaced each time.
    Q_INVOKABLE QString imagePath() const;
    // Hands `text` and the image at `imagePath` (which may be empty) to the platform.
    Q_INVOKABLE void share(const QString& text, const QString& imagePath);

signals:
    // Whatever was shared, for the tests and for a "Copied" note.
    void shared(const QString& text);

private:
    std::unique_ptr<platform::ShareDevice> device_;
};

}  // namespace countdown::app
