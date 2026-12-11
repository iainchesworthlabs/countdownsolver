// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/platform.hpp"

namespace countdown::platform {

PlatformInfo current() {
    // A page has no per-user directory that lasts, so there is no custom words.txt and no log file.
    // Settings are kept by QSettings in the browser's own storage.
    return PlatformInfo{"Web", {}};
}

void ensure_console_output() {
    // The browser has no terminal to attach to.
}

}  // namespace countdown::platform
