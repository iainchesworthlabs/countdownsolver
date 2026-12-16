// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/share_device.hpp"

#import <UIKit/UIKit.h>

// Compiled with ARC (apps/countdownsolver/CMakeLists.txt).

namespace countdown::platform {
namespace {

// The foremost view controller of the active window scene.
UIViewController* top_view_controller() {
    UIWindow* window = nil;
    for (UIScene* scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:[UIWindowScene class]] ||
            scene.activationState != UISceneActivationStateForegroundActive) {
            continue;
        }
        for (UIWindow* candidate in static_cast<UIWindowScene*>(scene).windows) {
            if (candidate.isKeyWindow) {
                window = candidate;
            }
        }
    }
    UIViewController* controller = window.rootViewController;
    while (controller.presentedViewController != nil) {
        controller = controller.presentedViewController;
    }
    return controller;
}

// The share sheet (UIActivityViewController) with the text and the image.
class IosShareDevice final : public ShareDevice {
public:
    [[nodiscard]] bool uses_share_sheet() const override { return true; }

    void share(const QString& text, const QString& image_path) override {
        UIViewController* presenter = top_view_controller();
        if (presenter == nil) {
            return;
        }
        NSMutableArray* items = [NSMutableArray arrayWithObject:text.toNSString()];
        if (!image_path.isEmpty()) {
            UIImage* image = [UIImage imageWithContentsOfFile:image_path.toNSString()];
            if (image != nil) {
                [items addObject:image];
            }
        }
        UIActivityViewController* sheet =
            [[UIActivityViewController alloc] initWithActivityItems:items applicationActivities:nil];
        // An iPad shows the sheet as a popover, which needs somewhere to point from.
        sheet.popoverPresentationController.sourceView = presenter.view;
        sheet.popoverPresentationController.sourceRect =
            CGRectMake(CGRectGetMidX(presenter.view.bounds), CGRectGetMidY(presenter.view.bounds), 1, 1);
        [presenter presentViewController:sheet animated:YES completion:nil];
    }
};

}  // namespace

std::unique_ptr<ShareDevice> make_share_device() {
    return std::make_unique<IosShareDevice>();
}

}  // namespace countdown::platform
