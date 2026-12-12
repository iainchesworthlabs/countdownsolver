// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>

namespace countdown::app {

// The preferences that survive a restart, other than the display language
// (which LanguageManager owns): the theme and the Settings page's solver
// options. Exposed to QML as the `preferences` context property; Theme.qml and
// AppState.qml seed themselves from it and write every change straight back.
//
// Everything is read from QSettings once, in the constructor. main() builds
// this before it loads any QML, so the singletons start out holding the saved
// values and the first frame is already the right theme - there is no frame
// of the default theme to flash through.
//
// Every setter validates (an unknown theme, an out-of-range number) and keeps
// the previous value rather than storing something the UI can't represent, so
// a hand-edited settings file can never wedge the app.
//
// Keys follow the "group/name" style `language/code` already uses:
// appearance/theme, appearance/reduceMotion, solver/minLen, solver/maxResults,
// solver/flagInexact, feedback/sound, feedback/haptics, game/clockSeconds, game/difficulty.
//
// The "use the full dictionary" choice is deliberately not persisted: it's
// only meaningful once the deferred dictionary load has finished and a
// custom words.txt turned out to exist, so restoring it belongs with
// Solver's load sequence, not here.
class Preferences : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString theme READ theme WRITE setTheme NOTIFY themeChanged)
    Q_PROPERTY(int minLen READ minLen WRITE setMinLen NOTIFY minLenChanged)
    Q_PROPERTY(int maxResults READ maxResults WRITE setMaxResults NOTIFY maxResultsChanged)
    Q_PROPERTY(bool flagInexact READ flagInexact WRITE setFlagInexact NOTIFY flagInexactChanged)
    Q_PROPERTY(bool reduceMotion READ reduceMotion WRITE setReduceMotion NOTIFY reduceMotionChanged)
    Q_PROPERTY(bool soundEnabled READ soundEnabled WRITE setSoundEnabled NOTIFY soundEnabledChanged)
    Q_PROPERTY(bool hapticsEnabled READ hapticsEnabled WRITE setHapticsEnabled NOTIFY
                   hapticsEnabledChanged)
    Q_PROPERTY(int clockSeconds READ clockSeconds WRITE setClockSeconds NOTIFY clockSecondsChanged)
    Q_PROPERTY(QString difficulty READ difficulty WRITE setDifficulty NOTIFY difficultyChanged)

public:
    // The defaults a fresh install starts with (also what AppState.qml and
    // Theme.qml fall back to when no Preferences is registered at all).
    static constexpr int kDefaultMinLen = 4;
    static constexpr int kMinLenLow = 3;
    static constexpr int kMinLenHigh = 5;
    static constexpr int kDefaultMaxResults = 60;
    static constexpr int kMaxResultsLow = 20;
    static constexpr int kMaxResultsHigh = 150;

    // Play, Daily and Host: the length of a round in seconds (30, 60, or 0 for no clock), and the
    // difficulty of the rounds Play and Host deal ("easy", "normal", "hard").
    static constexpr int kDefaultClockSeconds = 30;
    static constexpr const char* kDefaultDifficulty = "normal";

    explicit Preferences(QObject* parent = nullptr);

    // "light" | "dark" | "system".
    [[nodiscard]] QString theme() const { return theme_; }
    [[nodiscard]] int minLen() const noexcept { return min_len_; }
    [[nodiscard]] int maxResults() const noexcept { return max_results_; }
    [[nodiscard]] bool flagInexact() const noexcept { return flag_inexact_; }
    // Off by default; the operating system's own preference applies as well
    // (Motion.qml).
    [[nodiscard]] bool reduceMotion() const noexcept { return reduce_motion_; }
    // Off by default: an app should not make a noise until asked to.
    [[nodiscard]] bool soundEnabled() const noexcept { return sound_enabled_; }
    // On by default; it only does anything on a device that can vibrate.
    [[nodiscard]] bool hapticsEnabled() const noexcept { return haptics_enabled_; }

    [[nodiscard]] int clockSeconds() const noexcept { return clock_seconds_; }
    [[nodiscard]] QString difficulty() const { return difficulty_; }

    // Each returns without changing anything if `value` isn't valid, or is
    // already the current value.
    void setTheme(const QString& value);
    void setMinLen(int value);
    void setMaxResults(int value);
    void setFlagInexact(bool value);
    void setReduceMotion(bool value);
    void setSoundEnabled(bool value);
    void setHapticsEnabled(bool value);
    void setClockSeconds(int value);
    void setDifficulty(const QString& value);

signals:
    void themeChanged();
    void minLenChanged();
    void maxResultsChanged();
    void flagInexactChanged();
    void reduceMotionChanged();
    void soundEnabledChanged();
    void hapticsEnabledChanged();
    void clockSecondsChanged();
    void difficultyChanged();

private:
    QString theme_;
    int min_len_;
    int max_results_;
    bool flag_inexact_;
    bool reduce_motion_;
    bool sound_enabled_;
    bool haptics_enabled_;
    int clock_seconds_;
    QString difficulty_;
};

}  // namespace countdown::app
