// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "platform/feedback_device.hpp"

#include "feedback/clip_file.hpp"

#include <QCoreApplication>
#include <QHash>
#include <QJniEnvironment>
#include <QJniObject>

#include <array>
#include <span>

namespace countdown::platform {
namespace {

// android.media.AudioManager.STREAM_MUSIC: the volume the buttons change.
constexpr jint kMusicStream = 3;
// How many effects can sound at once.
constexpr jint kStreams = 4;

// android.os.Vibrator for the haptics (needs the VIBRATE permission in
// AndroidManifest.xml) and android.media.SoundPool for the sounds. Every API
// used exists at the app's minimum level, 28.
class AndroidFeedbackDevice final : public FeedbackDevice {
public:
    AndroidFeedbackDevice() {
        const QJniObject context = QNativeInterface::QAndroidApplication::context();
        if (!context.isValid()) {
            return;
        }
        const QJniObject service = QJniObject::fromString(QStringLiteral("vibrator"));
        vibrator_ =
            context.callObjectMethod("getSystemService", "(Ljava/lang/String;)Ljava/lang/Object;",
                                     service.object<jstring>());
    }
    AndroidFeedbackDevice(const AndroidFeedbackDevice&) = delete;
    AndroidFeedbackDevice& operator=(const AndroidFeedbackDevice&) = delete;
    AndroidFeedbackDevice(AndroidFeedbackDevice&&) = delete;
    AndroidFeedbackDevice& operator=(AndroidFeedbackDevice&&) = delete;
    ~AndroidFeedbackDevice() override {
        if (pool_.isValid()) {
            pool_.callMethod<void>("release", "()V");
        }
    }

    [[nodiscard]] bool can_vibrate() const override {
        return vibrator_.isValid() && vibrator_.callMethod<jboolean>("hasVibrator", "()Z");
    }

    void vibrate(Haptic haptic) override {
        if (!vibrator_.isValid()) {
            return;
        }
        // Waveforms alternate off and on, in milliseconds, starting off.
        switch (haptic) {
            case Haptic::kLight:
                pulse(std::array<jlong, 2>{0, 12});
                break;
            case Haptic::kMedium:
                pulse(std::array<jlong, 2>{0, 25});
                break;
            case Haptic::kHeavy:
                pulse(std::array<jlong, 2>{0, 70});
                break;
            case Haptic::kDoubleLight:
                pulse(std::array<jlong, 4>{0, 12, 80, 12});
                break;
            case Haptic::kSuccess:
                pulse(std::array<jlong, 4>{0, 20, 70, 45});
                break;
        }
    }

    // SoundPool loads in the background and drops a play() that comes first, so
    // the clips are loaded as soon as sound is switched on.
    void prepare(const QStringList& clips) override {
        for (const QString& clip : clips) {
            load(clip);
        }
    }

    void play(const QString& clip) override {
        const jint id = load(clip);
        if (id > 0) {
            // id, left volume, right volume, priority, loop, rate.
            pool_.callMethod<jint>("play", "(IFFIIF)I", id, 1.0F, 1.0F, jint{1}, jint{0}, 1.0F);
        }
    }

private:
    void pulse(std::span<const jlong> timings) {
        QJniEnvironment environment;
        const auto size = static_cast<jsize>(timings.size());
        jlongArray array = environment->NewLongArray(size);
        if (array == nullptr) {
            return;
        }
        environment->SetLongArrayRegion(array, 0, size, timings.data());
        // -1: do not repeat.
        const QJniObject effect = QJniObject::callStaticObjectMethod(
            "android/os/VibrationEffect", "createWaveform", "([JI)Landroid/os/VibrationEffect;",
            array, jint{-1});
        environment->DeleteLocalRef(array);
        if (effect.isValid()) {
            vibrator_.callMethod<void>("vibrate", "(Landroid/os/VibrationEffect;)V",
                                       effect.object());
        }
    }

    // The SoundPool id of `clip`, loading it if need be; 0 if it cannot be.
    jint load(const QString& clip) {
        if (const auto found = ids_.constFind(clip); found != ids_.constEnd()) {
            return *found;
        }
        if (!pool_.isValid()) {
            // streams, stream type, quality (unused).
            pool_ =
                QJniObject("android/media/SoundPool", "(III)V", kStreams, kMusicStream, jint{0});
        }
        const QString file = countdown::app::clip_file(clip);
        if (!pool_.isValid() || file.isEmpty()) {
            return 0;
        }
        const QJniObject path = QJniObject::fromString(file);
        const jint id = pool_.callMethod<jint>("load", "(Ljava/lang/String;I)I",
                                               path.object<jstring>(), jint{1});
        ids_.insert(clip, id);
        return id;
    }

    QJniObject vibrator_;
    QJniObject pool_;
    QHash<QString, jint> ids_;
};

}  // namespace

std::unique_ptr<FeedbackDevice> make_feedback_device() {
    return std::make_unique<AndroidFeedbackDevice>();
}

}  // namespace countdown::platform
