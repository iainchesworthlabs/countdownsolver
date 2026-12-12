// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>
#include <QStringList>
#include <QVariantList>
#include <QVariantMap>

#include <chrono>
#include <optional>
#include <vector>

namespace countdown::app {

// What the game keeps on the device: the Daily history (and the Daily round under way), the
// statistics, and the Host game under way. Nothing leaves the device.
//
// It lives in the same QSettings store as Preferences, under keys of its own that no earlier
// release used (so an upgrade changes none of the saved settings):
//
//   data/version     1
//   data/daily       JSON array, one object per date, oldest first
//   data/statistics  JSON object
//   data/host        JSON object, the Host game under way
//
// Every read is checked. A value that is not valid JSON of the expected shape is not used and is
// not thrown away: it is copied to "<key>.unreadable" (replacing an earlier copy) and the original
// key is cleared. A store marked with a version newer than this release knows is left exactly as it
// is and read-only, so that going back to an older release cannot destroy what a newer one wrote.
//
// Dates are ISO text, "YYYY-MM-DD", the player's local date.
class GameStore : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool readOnly READ readOnly CONSTANT)

public:
    static constexpr int kVersion = 1;

    explicit GameStore(QObject* parent = nullptr);

    [[nodiscard]] bool readOnly() const noexcept { return read_only_; }

    // The record saved for a date, or an empty map. A record is whatever the Daily screens put in
    // it plus `date` (text) and `completed` (bool, set by saveDaily from `rounds`: true when five
    // rounds each have `submitted` true).
    Q_INVOKABLE QVariantMap dailyRecord(const QString& date) const;
    // Replaces the record for map["date"]. False if the date is not valid, `rounds` is not a list
    // of at most five maps, or the store is read-only. A completed date is never replaced by one
    // that is not completed, so moving the device's date back cannot replay it.
    Q_INVOKABLE bool saveDaily(const QVariantMap& record);
    // Every saved record, oldest first.
    Q_INVOKABLE QVariantList dailyHistory() const;
    // The completed dates, oldest first, as ISO text.
    Q_INVOKABLE QStringList completedDates() const;
    Q_INVOKABLE int currentStreak(const QString& today) const;
    Q_INVOKABLE int bestStreak() const;

    // { letters, numbers, conundrum: { played, points, fullPoints }, longestWord, exactNumbers }
    Q_INVOKABLE QVariantMap statistics() const;
    // Counts one finished round of Play or Daily. `round` is
    // { type: "letters"|"numbers"|"conundrum", points, maxPoints, wordLength, exact }.
    Q_INVOKABLE bool recordRound(const QVariantMap& round);
    // The Daily history and the statistics go; the settings, words.txt and the Host game stay.
    Q_INVOKABLE void resetStatisticsAndHistory();

    Q_INVOKABLE QVariantMap hostGame() const;
    Q_INVOKABLE bool saveHostGame(const QVariantMap& game);
    Q_INVOKABLE void clearHostGame();

signals:
    // After any change to the history or statistics, so screens showing them can read again.
    void changed();

private:
    [[nodiscard]] std::optional<QVariantList> readList(const char* key) const;
    [[nodiscard]] std::optional<QVariantMap> readMap(const char* key) const;
    void setAside(const char* key, const QByteArray& raw) const;
    void write(const char* key, const QVariant& value) const;

    bool read_only_ = false;
};

// Parses "YYYY-MM-DD"; nullopt if it is not a real date.
[[nodiscard]] std::optional<std::chrono::year_month_day> parse_iso_date(const QString& text);
[[nodiscard]] QString format_iso_date(std::chrono::year_month_day date);

}  // namespace countdown::app
