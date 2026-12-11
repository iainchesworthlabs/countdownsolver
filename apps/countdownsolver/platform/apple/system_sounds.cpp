// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/apple/system_sounds.hpp"

#include "feedback/clip_file.hpp"

#include <QByteArray>
#include <QFile>

#include <AudioToolbox/AudioToolbox.h>
#include <CoreFoundation/CoreFoundation.h>

namespace countdown::platform {

SystemSounds::~SystemSounds() {
    for (const std::uint32_t id : std::as_const(ids_)) {
        AudioServicesDisposeSystemSoundID(id);
    }
}

void SystemSounds::play(const QString& clip) {
    auto found = ids_.constFind(clip);
    if (found == ids_.constEnd()) {
        const QByteArray path = QFile::encodeName(countdown::app::clip_file(clip));
        if (path.isEmpty()) {
            return;
        }
        CFURLRef url = CFURLCreateFromFileSystemRepresentation(
            kCFAllocatorDefault, reinterpret_cast<const UInt8*>(path.constData()),
            static_cast<CFIndex>(path.size()), false);
        if (url == nullptr) {
            return;
        }
        SystemSoundID id = 0;
        const OSStatus status = AudioServicesCreateSystemSoundID(url, &id);
        CFRelease(url);
        if (status != kAudioServicesNoError) {
            return;
        }
        found = ids_.insert(clip, id);
    }
    AudioServicesPlaySystemSound(*found);
}

}  // namespace countdown::platform
