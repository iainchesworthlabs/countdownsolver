// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "preferences.hpp"

#include <QSettings>

#include <algorithm>
#include <array>

namespace countdown::app {
namespace {

constexpr auto kThemeKey = "appearance/theme";
constexpr auto kReduceMotionKey = "appearance/reduceMotion";
constexpr auto kMinLenKey = "solver/minLen";
constexpr auto kMaxResultsKey = "solver/maxResults";
constexpr auto kFlagInexactKey = "solver/flagInexact";
constexpr auto kSoundKey = "feedback/sound";
constexpr auto kHapticsKey = "feedback/haptics";
constexpr auto kClockKey = "game/clockSeconds";
constexpr auto kDifficultyKey = "game/difficulty";

constexpr auto kDefaultTheme = "system";
constexpr std::array<const char*, 3> kThemes{{"light", "dark", "system"}};

[[nodiscard]] bool is_valid_theme(const QString& value) {
    return std::ranges::any_of(
        kThemes, [&value](const char* theme) { return value == QLatin1String(theme); });
}

[[nodiscard]] bool is_valid_clock(int value) {
    return value == 0 || value == 30 || value == 60;
}

[[nodiscard]] bool is_valid_difficulty(const QString& value) {
    return value == QLatin1String("easy") || value == QLatin1String("normal") ||
           value == QLatin1String("hard");
}

[[nodiscard]] bool is_valid_min_len(int value) {
    return value >= Preferences::kMinLenLow && value <= Preferences::kMinLenHigh;
}

[[nodiscard]] bool is_valid_max_results(int value) {
    return value >= Preferences::kMaxResultsLow && value <= Preferences::kMaxResultsHigh;
}

// Reads `key` as an int, or returns `fallback` if it's absent, isn't a number,
// or fails `is_valid` - a saved value that no longer makes sense is treated as
// "never saved", not as an error.
template <typename Validator>
[[nodiscard]] int read_int(const QSettings& settings, const char* key, int fallback,
                           Validator is_valid) {
    bool ok = false;
    const int value = settings.value(QLatin1String(key)).toInt(&ok);
    return (ok && is_valid(value)) ? value : fallback;
}

void store(const char* key, const QVariant& value) {
    QSettings settings;
    settings.setValue(QLatin1String(key), value);
}

}  // namespace

Preferences::Preferences(QObject* parent) : QObject(parent) {
    const QSettings settings;

    const QString saved_theme = settings.value(QLatin1String(kThemeKey)).toString();
    theme_ = is_valid_theme(saved_theme) ? saved_theme : QString::fromLatin1(kDefaultTheme);

    min_len_ = read_int(settings, kMinLenKey, kDefaultMinLen, is_valid_min_len);
    max_results_ = read_int(settings, kMaxResultsKey, kDefaultMaxResults, is_valid_max_results);

    // toBool() maps an absent key (an invalid QVariant) to false, so the
    // default has to be passed through value() itself.
    flag_inexact_ = settings.value(QLatin1String(kFlagInexactKey), true).toBool();
    reduce_motion_ = settings.value(QLatin1String(kReduceMotionKey), false).toBool();
    sound_enabled_ = settings.value(QLatin1String(kSoundKey), false).toBool();
    haptics_enabled_ = settings.value(QLatin1String(kHapticsKey), true).toBool();
    clock_seconds_ = read_int(settings, kClockKey, kDefaultClockSeconds, is_valid_clock);
    const QString saved_difficulty = settings.value(QLatin1String(kDifficultyKey)).toString();
    difficulty_ = is_valid_difficulty(saved_difficulty) ? saved_difficulty
                                                        : QString::fromLatin1(kDefaultDifficulty);
}

void Preferences::setTheme(const QString& value) {
    if (!is_valid_theme(value) || value == theme_) {
        return;
    }
    theme_ = value;
    store(kThemeKey, theme_);
    emit themeChanged();
}

void Preferences::setMinLen(int value) {
    if (!is_valid_min_len(value) || value == min_len_) {
        return;
    }
    min_len_ = value;
    store(kMinLenKey, min_len_);
    emit minLenChanged();
}

void Preferences::setMaxResults(int value) {
    if (!is_valid_max_results(value) || value == max_results_) {
        return;
    }
    max_results_ = value;
    store(kMaxResultsKey, max_results_);
    emit maxResultsChanged();
}

void Preferences::setFlagInexact(bool value) {
    if (value == flag_inexact_) {
        return;
    }
    flag_inexact_ = value;
    store(kFlagInexactKey, flag_inexact_);
    emit flagInexactChanged();
}

void Preferences::setReduceMotion(bool value) {
    if (value == reduce_motion_) {
        return;
    }
    reduce_motion_ = value;
    store(kReduceMotionKey, reduce_motion_);
    emit reduceMotionChanged();
}

void Preferences::setSoundEnabled(bool value) {
    if (value == sound_enabled_) {
        return;
    }
    sound_enabled_ = value;
    store(kSoundKey, sound_enabled_);
    emit soundEnabledChanged();
}

void Preferences::setHapticsEnabled(bool value) {
    if (value == haptics_enabled_) {
        return;
    }
    haptics_enabled_ = value;
    store(kHapticsKey, haptics_enabled_);
    emit hapticsEnabledChanged();
}

void Preferences::setClockSeconds(int value) {
    if (!is_valid_clock(value) || value == clock_seconds_) {
        return;
    }
    clock_seconds_ = value;
    store(kClockKey, clock_seconds_);
    emit clockSecondsChanged();
}

void Preferences::setDifficulty(const QString& value) {
    if (!is_valid_difficulty(value) || value == difficulty_) {
        return;
    }
    difficulty_ = value;
    store(kDifficultyKey, difficulty_);
    emit difficultyChanged();
}

}  // namespace countdown::app
