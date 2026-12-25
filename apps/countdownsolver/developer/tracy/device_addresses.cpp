// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "developer/device_addresses.hpp"

#include <QAbstractSocket>
#include <QHostAddress>
#include <QNetworkAddressEntry>
#include <QNetworkInterface>

namespace countdown::app {

QStringList device_addresses() {
    constexpr auto runs = QNetworkInterface::IsUp | QNetworkInterface::IsRunning;
    constexpr auto elsewhere = QNetworkInterface::IsLoopBack | QNetworkInterface::IsPointToPoint;
    QStringList version_4;
    QStringList version_6;
    const auto links = QNetworkInterface::allInterfaces();
    for (const QNetworkInterface& link : links) {
        if ((link.flags() & runs) != runs || (link.flags() & elsewhere)) {
            continue;
        }
        const auto entries = link.addressEntries();
        for (const QNetworkAddressEntry& entry : entries) {
            const QHostAddress address = entry.ip();
            if (address.isLoopback() || address.isLinkLocal()) {
                continue;
            }
            const bool is_4 = address.protocol() == QAbstractSocket::IPv4Protocol;
            (is_4 ? version_4 : version_6).push_back(address.toString());
        }
    }
    return version_4.isEmpty() ? version_6 : version_4;
}

}  // namespace countdown::app
