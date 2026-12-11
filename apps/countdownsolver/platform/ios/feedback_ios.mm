// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include "platform/apple/system_sounds.hpp"

#import <UIKit/UIKit.h>

// Compiled with ARC (apps/countdownsolver/CMakeLists.txt), so the generators
// held below are retained and released with the object.

namespace countdown::platform {
namespace {

// The gap between the two taps of a "double light".
constexpr int64_t kDoubleTapGapNs = 90 * NSEC_PER_MSEC;

class IosFeedbackDevice final : public FeedbackDevice {
public:
    IosFeedbackDevice()
        : light_([[UIImpactFeedbackGenerator alloc]
              initWithStyle:UIImpactFeedbackStyleLight]),
          medium_([[UIImpactFeedbackGenerator alloc]
              initWithStyle:UIImpactFeedbackStyleMedium]),
          heavy_([[UIImpactFeedbackGenerator alloc]
              initWithStyle:UIImpactFeedbackStyleHeavy]),
          notification_([[UINotificationFeedbackGenerator alloc] init]) {}

    // An iPad has no Taptic Engine: the generators do nothing there.
    [[nodiscard]] bool can_vibrate() const override {
        return UIDevice.currentDevice.userInterfaceIdiom == UIUserInterfaceIdiomPhone;
    }

    void vibrate(Haptic haptic) override {
        switch (haptic) {
            case Haptic::kLight:
                [light_ impactOccurred];
                break;
            case Haptic::kMedium:
                [medium_ impactOccurred];
                break;
            case Haptic::kHeavy:
                [heavy_ impactOccurred];
                break;
            case Haptic::kDoubleLight: {
                [light_ impactOccurred];
                UIImpactFeedbackGenerator* light = light_;
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, kDoubleTapGapNs),
                               dispatch_get_main_queue(), ^{
                                 [light impactOccurred];
                               });
                break;
            }
            case Haptic::kSuccess:
                [notification_ notificationOccurred:UINotificationFeedbackTypeSuccess];
                break;
        }
    }

    void play(const QString& clip) override { sounds_.play(clip); }

private:
    UIImpactFeedbackGenerator* light_;
    UIImpactFeedbackGenerator* medium_;
    UIImpactFeedbackGenerator* heavy_;
    UINotificationFeedbackGenerator* notification_;
    SystemSounds sounds_;
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<IosFeedbackDevice>();
}

}  // namespace countdown::platform
