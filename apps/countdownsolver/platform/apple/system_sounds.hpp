// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QHash>
#include <QString>

#include <cstdint>

namespace countdown::platform {

// Short sounds through AudioToolbox's System Sound Services, shared by macOS
// and iOS. On iOS they obey the ring/silent switch and mix with whatever else
// is playing, which is what a game's effects should do.
class SystemSounds {
public:
    SystemSounds() = default;
    SystemSounds(const SystemSounds&) = delete;
    SystemSounds& operator=(const SystemSounds&) = delete;
    SystemSounds(SystemSounds&&) = delete;
    SystemSounds& operator=(SystemSounds&&) = delete;
    ~SystemSounds();

    void play(const QString& clip);

private:
    QHash<QString, std::uint32_t> ids_;  // SystemSoundID
};

}  // namespace countdown::platform
