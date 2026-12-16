// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/share_device.hpp"

#include <QCoreApplication>
#include <QJniEnvironment>
#include <QJniObject>

namespace countdown::platform {
namespace {

// android.content.Intent.FLAG_ACTIVITY_NEW_TASK
constexpr jint kNewTask = 0x10000000;

// The share sheet (an ACTION_SEND chooser) with the text. Sharing the image as well needs a
// FileProvider declared in AndroidManifest.xml, which this does not set up: the text is shared.
class AndroidShareDevice final : public ShareDevice {
public:
    [[nodiscard]] bool uses_share_sheet() const override { return true; }

    void share(const QString& text, const QString& /*image_path*/) override {
        const QJniObject context = QNativeInterface::QAndroidApplication::context();
        if (!context.isValid()) {
            return;
        }
        QJniObject intent("android/content/Intent");
        intent.callObjectMethod(
            "setAction", "(Ljava/lang/String;)Landroid/content/Intent;",
            QJniObject::fromString(QStringLiteral("android.intent.action.SEND")).object<jstring>());
        intent.callObjectMethod(
            "setType", "(Ljava/lang/String;)Landroid/content/Intent;",
            QJniObject::fromString(QStringLiteral("text/plain")).object<jstring>());
        intent.callObjectMethod(
            "putExtra", "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;",
            QJniObject::fromString(QStringLiteral("android.intent.extra.TEXT")).object<jstring>(),
            QJniObject::fromString(text).object<jstring>());
        const QJniObject chooser = QJniObject::callStaticObjectMethod(
            "android/content/Intent", "createChooser",
            "(Landroid/content/Intent;Ljava/lang/CharSequence;)Landroid/content/Intent;",
            intent.object(), QJniObject::fromString(QString()).object<jstring>());
        chooser.callObjectMethod("addFlags", "(I)Landroid/content/Intent;", kNewTask);
        context.callMethod<void>("startActivity", "(Landroid/content/Intent;)V", chooser.object());
    }
};

}  // namespace

std::unique_ptr<ShareDevice> make_share_device() {
    return std::make_unique<AndroidShareDevice>();
}

}  // namespace countdown::platform
