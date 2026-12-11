// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include "platform/apple/system_sounds.hpp"

namespace countdown::platform {
namespace {

class MacFeedbackDevice final : public FeedbackDevice {
public:
    void play(const QString& clip) override { sounds_.play(clip); }

private:
    SystemSounds sounds_;
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<MacFeedbackDevice>();
}

}  // namespace countdown::platform
