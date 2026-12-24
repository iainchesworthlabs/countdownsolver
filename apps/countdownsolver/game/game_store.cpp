// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "game/game_store.hpp"

#include <countdown/profiling/zones.hpp>
#include <countdown/statistics.hpp>

#include "logging/logging.hpp"

#include <QByteArray>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QSettings>

#include <algorithm>
#include <span>

namespace countdown::app {
namespace {

constexpr auto kVersionKey = "data/version";
constexpr auto kDailyKey = "data/daily";
constexpr auto kStatisticsKey = "data/statistics";
constexpr auto kHostKey = "data/host";

constexpr int kRoundsPerDay = 5;

[[nodiscard]] QByteArray raw_value(const char* key) {
    const QSettings settings;
    return settings.value(QLatin1String(key)).toByteArray();
}

[[nodiscard]] QVariantMap normalised_totals(const QVariantMap& saved) {
    QVariantMap result;
    for (const char* type : {"letters", "numbers", "conundrum"}) {
        const QVariantMap round = saved.value(QLatin1String(type)).toMap();
        QVariantMap totals;
        for (const char* field : {"played", "points", "fullPoints"}) {
            totals[QLatin1String(field)] = std::max(round.value(QLatin1String(field)).toInt(), 0);
        }
        result[QLatin1String(type)] = totals;
    }
    result[QStringLiteral("longestWord")] = std::max(saved.value("longestWord").toInt(), 0);
    result[QStringLiteral("exactNumbers")] = std::max(saved.value("exactNumbers").toInt(), 0);
    return result;
}

}  // namespace

std::optional<std::chrono::year_month_day> parse_iso_date(const QString& text) {
    static const QRegularExpression pattern(QStringLiteral("^(\\d{4})-(\\d{2})-(\\d{2})$"));
    const auto match = pattern.match(text);
    if (!match.hasMatch()) {
        return std::nullopt;
    }
    const std::chrono::year_month_day date{
        std::chrono::year{match.captured(1).toInt()},
        std::chrono::month{static_cast<unsigned>(match.captured(2).toInt())},
        std::chrono::day{static_cast<unsigned>(match.captured(3).toInt())}};
    if (!date.ok()) {
        return std::nullopt;
    }
    return date;
}

QString format_iso_date(std::chrono::year_month_day date) {
    return QStringLiteral("%1-%2-%3")
        .arg(static_cast<int>(date.year()), 4, 10, QLatin1Char('0'))
        .arg(static_cast<unsigned>(date.month()), 2, 10, QLatin1Char('0'))
        .arg(static_cast<unsigned>(date.day()), 2, 10, QLatin1Char('0'));
}

GameStore::GameStore(QObject* parent) : QObject(parent) {
    QSettings settings;
    const QVariant version = settings.value(QLatin1String(kVersionKey));
    if (!version.isValid()) {
        // A first run, or an upgrade from a release that kept only settings: nothing to convert.
        settings.setValue(QLatin1String(kVersionKey), kVersion);
        return;
    }
    bool ok = false;
    const int saved = version.toInt(&ok);
    if (ok && saved > kVersion) {
        read_only_ = true;
        qCWarning(lcApp) << "game data is version" << saved << "; this release reads version"
                         << kVersion << "and will leave it alone";
    }
}

void GameStore::setAside(const char* key, const QByteArray& raw) const {
    if (read_only_) {
        return;
    }
    qCWarning(lcApp) << "saved game data" << key << "is unreadable; keeping a copy";
    QSettings settings;
    settings.setValue(QLatin1String(key) + QLatin1String(".unreadable"), raw);
    settings.remove(QLatin1String(key));
}

void GameStore::write(const char* key, const QVariant& value) const {
    COUNTDOWN_PROFILE_ZONE("save: write");
    QSettings settings;
    if (value.metaType().id() == QMetaType::QVariantList) {
        settings.setValue(QLatin1String(key),
                          QJsonDocument(QJsonArray::fromVariantList(value.toList()))
                              .toJson(QJsonDocument::Compact));
    } else {
        settings.setValue(QLatin1String(key),
                          QJsonDocument(QJsonObject::fromVariantMap(value.toMap()))
                              .toJson(QJsonDocument::Compact));
    }
}

std::optional<QVariantList> GameStore::readList(const char* key) const {
    const QByteArray raw = raw_value(key);
    if (raw.isEmpty()) {
        return QVariantList{};
    }
    const QJsonDocument document = QJsonDocument::fromJson(raw);
    if (!document.isArray()) {
        setAside(key, raw);
        return std::nullopt;
    }
    return document.array().toVariantList();
}

std::optional<QVariantMap> GameStore::readMap(const char* key) const {
    const QByteArray raw = raw_value(key);
    if (raw.isEmpty()) {
        return QVariantMap{};
    }
    const QJsonDocument document = QJsonDocument::fromJson(raw);
    if (!document.isObject()) {
        setAside(key, raw);
        return std::nullopt;
    }
    return document.object().toVariantMap();
}

QVariantMap GameStore::dailyRecord(const QString& date) const {
    for (const QVariant& entry : dailyHistory()) {
        if (entry.toMap().value(QStringLiteral("date")).toString() == date) {
            return entry.toMap();
        }
    }
    return {};
}

QVariantList GameStore::dailyHistory() const {
    QVariantList valid;
    for (const QVariant& entry : readList(kDailyKey).value_or(QVariantList{})) {
        const QVariantMap record = entry.toMap();
        if (parse_iso_date(record.value(QStringLiteral("date")).toString())) {
            valid.push_back(record);
        }
    }
    return valid;
}

bool GameStore::saveDaily(const QVariantMap& record) {
    if (read_only_) {
        return false;
    }
    const QString date = record.value(QStringLiteral("date")).toString();
    const QVariant rounds = record.value(QStringLiteral("rounds"));
    if (!parse_iso_date(date) || !rounds.canConvert<QVariantList>() ||
        rounds.toList().size() > kRoundsPerDay) {
        return false;
    }
    QVariantMap stored = record;
    bool completed = rounds.toList().size() == kRoundsPerDay;
    for (const QVariant& round : rounds.toList()) {
        completed = completed && round.toMap().value(QStringLiteral("submitted")).toBool();
    }
    stored[QStringLiteral("completed")] = completed;

    QVariantList history = dailyHistory();
    bool replaced = false;
    for (QVariant& entry : history) {
        if (entry.toMap().value(QStringLiteral("date")).toString() != date) {
            continue;
        }
        if (entry.toMap().value(QStringLiteral("completed")).toBool() && !completed) {
            return false;
        }
        entry = stored;
        replaced = true;
    }
    if (!replaced) {
        history.push_back(stored);
        std::ranges::sort(history, [](const QVariant& a, const QVariant& b) {
            return a.toMap().value(QStringLiteral("date")).toString() <
                   b.toMap().value(QStringLiteral("date")).toString();
        });
    }
    write(kDailyKey, history);
    emit changed();
    return true;
}

QStringList GameStore::completedDates() const {
    QStringList dates;
    for (const QVariant& entry : dailyHistory()) {
        const QVariantMap record = entry.toMap();
        if (record.value(QStringLiteral("completed")).toBool()) {
            dates << record.value(QStringLiteral("date")).toString();
        }
    }
    return dates;
}

int GameStore::currentStreak(const QString& today) const {
    const auto now = parse_iso_date(today);
    if (!now) {
        return 0;
    }
    std::vector<std::chrono::year_month_day> dates;
    for (const QString& date : completedDates()) {
        if (const auto parsed = parse_iso_date(date)) {
            dates.push_back(*parsed);
        }
    }
    return countdown::statistics::current_streak(dates, *now);
}

int GameStore::bestStreak() const {
    std::vector<std::chrono::year_month_day> dates;
    for (const QString& date : completedDates()) {
        if (const auto parsed = parse_iso_date(date)) {
            dates.push_back(*parsed);
        }
    }
    return countdown::statistics::best_streak(dates);
}

QVariantMap GameStore::statistics() const {
    return normalised_totals(readMap(kStatisticsKey).value_or(QVariantMap{}));
}

bool GameStore::recordRound(const QVariantMap& round) {
    if (read_only_) {
        return false;
    }
    const QString type = round.value(QStringLiteral("type")).toString();
    if (type != QLatin1String("letters") && type != QLatin1String("numbers") &&
        type != QLatin1String("conundrum")) {
        return false;
    }
    const int points = std::max(round.value(QStringLiteral("points")).toInt(), 0);
    const int maximum = round.value(QStringLiteral("maxPoints")).toInt();

    QVariantMap saved = statistics();
    QVariantMap totals = saved.value(type).toMap();
    totals[QStringLiteral("played")] = totals.value(QStringLiteral("played")).toInt() + 1;
    totals[QStringLiteral("points")] = totals.value(QStringLiteral("points")).toInt() + points;
    if (maximum > 0 && points >= maximum) {
        totals[QStringLiteral("fullPoints")] =
            totals.value(QStringLiteral("fullPoints")).toInt() + 1;
    }
    saved[type] = totals;
    if (type == QLatin1String("letters") && points > 0) {
        saved[QStringLiteral("longestWord")] =
            std::max(saved.value(QStringLiteral("longestWord")).toInt(),
                     round.value(QStringLiteral("wordLength")).toInt());
    }
    if (type == QLatin1String("numbers") && round.value(QStringLiteral("exact")).toBool()) {
        saved[QStringLiteral("exactNumbers")] =
            saved.value(QStringLiteral("exactNumbers")).toInt() + 1;
    }
    write(kStatisticsKey, saved);
    emit changed();
    return true;
}

void GameStore::resetStatisticsAndHistory() {
    if (read_only_) {
        return;
    }
    QSettings settings;
    settings.remove(QLatin1String(kDailyKey));
    settings.remove(QLatin1String(kStatisticsKey));
    emit changed();
}

QVariantMap GameStore::hostGame() const {
    return readMap(kHostKey).value_or(QVariantMap{});
}

bool GameStore::saveHostGame(const QVariantMap& game) {
    if (read_only_) {
        return false;
    }
    write(kHostKey, game);
    return true;
}

void GameStore::clearHostGame() {
    if (read_only_) {
        return;
    }
    QSettings settings;
    settings.remove(QLatin1String(kHostKey));
}

}  // namespace countdown::app
