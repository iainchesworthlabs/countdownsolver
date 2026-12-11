// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "feedback/clip_file.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QStandardPaths>

namespace countdown::app {

QString clip_file(const QString& resource) {
    QFile bundled(resource);
    const QString cache = QStandardPaths::writableLocation(QStandardPaths::CacheLocation);
    if (cache.isEmpty() || !bundled.open(QIODevice::ReadOnly)) {
        return {};
    }
    const QByteArray data = bundled.readAll();

    const QDir directory(cache + QStringLiteral("/sounds"));
    const QString path = directory.filePath(QFileInfo(resource).fileName());
    if (QFile existing(path); existing.open(QIODevice::ReadOnly) && existing.readAll() == data) {
        return path;
    }

    if (!directory.mkpath(QStringLiteral("."))) {
        return {};
    }
    QSaveFile file(path);
    if (!file.open(QIODevice::WriteOnly) || file.write(data) != data.size() || !file.commit()) {
        return {};
    }
    return path;
}

}  // namespace countdown::app
