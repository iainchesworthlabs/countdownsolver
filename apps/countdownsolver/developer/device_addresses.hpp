// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QStringList>

namespace countdown::app {

// The addresses at which a computer on the same network may reach this device, for the Connect
// field of Tracy: IPv4 alone where there is any, and IPv6 otherwise. Mobile data, VPNs and
// addresses that hold on one link only are left out. Empty in a build without the profiler: CMake
// picks the implementation (developer/tracy or developer/none).
[[nodiscard]] QStringList device_addresses();

}  // namespace countdown::app
