// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "share/share_service.hpp"

#include "platform/share_device.hpp"

#include <QDir>
#include <QStandardPaths>

#include <utility>

namespace countdown::app {

ShareService::ShareService(std::unique_ptr<platform::ShareDevice> device, QObject* parent)
    : QObject(parent), device_(std::move(device)) {}

ShareService::~ShareService() = default;

bool ShareService::usesShareSheet() const {
    return device_ && device_->uses_share_sheet();
}

QString ShareService::imagePath() const {
    return QDir(QStandardPaths::writableLocation(QStandardPaths::TempLocation))
        .filePath(QStringLiteral("countdown-solver-daily.png"));
}

void ShareService::share(const QString& text, const QString& imagePath) {
    if (device_) {
        device_->share(text, imagePath);
    }
    emit shared(text);
}

}  // namespace countdown::app
