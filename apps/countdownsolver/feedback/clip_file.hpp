// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QString>

namespace countdown::app {

// The path of a real file holding the bundled clip `resource`
// (":/sounds/pick.wav"), for the platform players that cannot read a Qt
// resource. The file is written to the cache directory the first time it is
// asked for, and again if the bundled sound has changed. Empty if it cannot be
// written.
[[nodiscard]] QString clip_file(const QString& resource);

}  // namespace countdown::app
