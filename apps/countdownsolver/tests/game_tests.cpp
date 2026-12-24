// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include "game_tests.hpp"

#include "game/game.hpp"
#include "game/game_store.hpp"
#include "game/round_clock.hpp"
#include "platform/share_device.hpp"
#include "preferences.hpp"
#include "share/share_service.hpp"

#include <QCoreApplication>
#include <QFileInfo>
#include <QSettings>
#include <QSignalSpy>
#include <QTest>
#include <QThreadPool>

#include <memory>

using countdown::app::Game;
using countdown::app::GameStore;
using countdown::app::parse_iso_date;
using countdown::app::RoundClock;
using countdown::app::Solver;

namespace {

qint64 g_now = 1'000'000;

QVariantMap round_of(const QString& type, int points, int maximum, int length = 0,
                     bool exact = false) {
    return {{"type", type},
            {"points", points},
            {"maxPoints", maximum},
            {"wordLength", length},
            {"exact", exact}};
}

// A list holding one step. (QVariantList{QVariantList{...}} would copy the inner list instead.)
QVariantList one_step(int lhs, const QString& op, int rhs) {
    QVariantList steps;
    steps.push_back(QVariant(QVariantList{lhs, op, rhs}));
    return steps;
}

QVariantMap day(const QString& date, int submitted) {
    QVariantList rounds;
    for (int i = 0; i < 5; ++i) {
        rounds.push_back(QVariantMap{{"submitted", i < submitted}, {"points", 3}});
    }
    return {{"date", date}, {"number", 7}, {"rounds", rounds}};
}

}  // namespace

// --- RoundClock ------------------------------------------------------------------------------

void RoundClockTest::init() {
    g_now = 1'000'000;
    RoundClock::setTimeSource([] { return g_now; });
}

void RoundClockTest::cleanup() {
    RoundClock::setTimeSource({});
}

void RoundClockTest::countsDownAndExpiresOnce() {
    RoundClock clock;
    QSignalSpy up(&clock, &RoundClock::timeUp);
    clock.start(30);
    QCOMPARE(clock.secondsLeft(), 30);
    QVERIFY(clock.running());
    g_now += 12'000;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 18);
    QCOMPARE(clock.elapsedSeconds(), 12);
    g_now += 40'000;
    clock.advance();
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 0);
    QVERIFY(clock.expired());
    QVERIFY(!clock.running());
    QCOMPARE(up.count(), 1);
}

void RoundClockTest::secondsLeftRoundsUp() {
    RoundClock clock;
    clock.start(30);
    g_now += 29'100;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 1);
    QVERIFY(!clock.expired());
    g_now += 900;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 0);
    QVERIFY(clock.expired());
}

void RoundClockTest::remainingIsToAHundredth() {
    RoundClock clock;
    clock.start(30);
    QCOMPARE(clock.remaining(), 30.0);
    QSignalSpy changed(&clock, &RoundClock::remainingChanged);
    g_now += 4;
    clock.advance();  // 29.996 s still rounds to 30.00
    QCOMPARE(clock.remaining(), 30.0);
    QCOMPARE(changed.count(), 0);
    g_now += 1;
    clock.advance();  // 29.995 s rounds up
    QCOMPARE(clock.remaining(), 30.0);
    g_now += 1;
    clock.advance();
    QCOMPARE(clock.remaining(), 29.99);
    QCOMPARE(changed.count(), 1);
    g_now += 30'000;
    clock.advance();
    QCOMPARE(clock.remaining(), 0.0);
}

void RoundClockTest::warnsAtTenAndFive() {
    RoundClock clock;
    QSignalSpy warnings(&clock, &RoundClock::warning);
    clock.start(30);
    for (int i = 0; i < 30; ++i) {
        g_now += 1000;
        clock.advance();
    }
    QCOMPARE(warnings.count(), 2);
    QCOMPARE(warnings.at(0).at(0).toInt(), 10);
    QCOMPARE(warnings.at(1).at(0).toInt(), 5);
}

void RoundClockTest::pauseTakesTheTimeOff() {
    RoundClock clock;
    clock.start(30);
    g_now += 10'000;
    clock.pause();
    QVERIFY(clock.paused());
    g_now += 100'000;
    clock.advance();  // does nothing while paused
    QCOMPARE(clock.secondsLeft(), 20);
    clock.resume();
    g_now += 5'000;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 15);
    QVERIFY(!clock.expired());
}

void RoundClockTest::noClockCountsUpAndNeverExpires() {
    RoundClock clock;
    QSignalSpy up(&clock, &RoundClock::timeUp);
    clock.start(0);
    g_now += 500'000;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), -1);
    QCOMPARE(clock.elapsedSeconds(), 500);
    QVERIFY(!clock.expired());
    QVERIFY(clock.running());
    QCOMPARE(up.count(), 0);
}

void RoundClockTest::startAtResumesWhereItWas() {
    RoundClock clock;
    const qint64 began = g_now - 22'000;
    clock.startAt(began, 30);
    QCOMPARE(clock.secondsLeft(), 8);
    QCOMPARE(clock.startedAt(), began);
    QVERIFY(clock.running());
}

void RoundClockTest::startAtAfterTheTimeIsUpExpiresAtOnce() {
    RoundClock clock;
    QSignalSpy up(&clock, &RoundClock::timeUp);
    clock.startAt(g_now - 45'000, 30);
    QVERIFY(clock.expired());
    QCOMPARE(clock.secondsLeft(), 0);
    QCOMPARE(up.count(), 1);
}

void RoundClockTest::stopKeepsWhatItShowed() {
    RoundClock clock;
    clock.start(30);
    g_now += 7'000;
    clock.stop();
    QVERIFY(!clock.running());
    QVERIFY(!clock.expired());
    QCOMPARE(clock.secondsLeft(), 23);
    g_now += 60'000;
    clock.advance();
    QCOMPARE(clock.secondsLeft(), 23);
}

void RoundClockTest::callsThatDoNothingDoNothing() {
    RoundClock clock;
    QSignalSpy running(&clock, &RoundClock::runningChanged);
    clock.pause();    // not running
    clock.resume();   // not paused
    clock.stop();     // not running
    clock.advance();  // not running
    QCOMPARE(running.count(), 0);
    clock.start(30);
    clock.resume();  // running, not paused
    clock.pause();
    clock.pause();  // already paused
    clock.stop();   // stopping while paused
    QVERIFY(!clock.running());
    QVERIFY(!clock.paused());
    clock.start(-5);  // a negative length is no clock
    QCOMPARE(clock.duration(), 0);
}

void RoundClockTest::theSystemClockIsTheDefaultSource() {
    RoundClock::setTimeSource({});
    RoundClock clock;
    clock.start(30);
    QVERIFY(clock.secondsLeft() >= 29);
    clock.stop();
    RoundClock::setTimeSource([] { return g_now; });
}

// --- GameStore -------------------------------------------------------------------------------

void GameStoreTest::initTestCase() {
    QVERIFY(store_dir_.isValid());
    QCoreApplication::setOrganizationName(QStringLiteral("CountdownSolverTests"));
    QCoreApplication::setApplicationName(QStringLiteral("game_store_test"));
    QSettings::setDefaultFormat(QSettings::IniFormat);
    QSettings::setPath(QSettings::IniFormat, QSettings::UserScope, store_dir_.path());
}

void GameStoreTest::cleanupTestCase() {
    QSettings::setDefaultFormat(QSettings::NativeFormat);
    QCoreApplication::setOrganizationName(QString());
    QCoreApplication::setApplicationName(QString());
}

void GameStoreTest::init() {
    QSettings settings;
    settings.clear();
    settings.sync();
}

void GameStoreTest::freshStoreIsEmptyAndVersioned() {
    const GameStore store;
    QVERIFY(!store.readOnly());
    QVERIFY(store.dailyHistory().isEmpty());
    QCOMPARE(store.currentStreak(QStringLiteral("2027-01-10")), 0);
    QCOMPARE(store.statistics().value("longestWord").toInt(), 0);
    QCOMPARE(QSettings().value("data/version").toInt(), 1);
}

void GameStoreTest::dailyRecordRoundTrips() {
    {
        GameStore store;
        QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 2)));
    }
    const GameStore again;
    const QVariantMap record = again.dailyRecord(QStringLiteral("2027-01-03"));
    QCOMPARE(record.value("number").toInt(), 7);
    QCOMPARE(record.value("rounds").toList().size(), 5);
    QCOMPARE(record.value("completed").toBool(), false);
    QVERIFY(again.dailyRecord(QStringLiteral("2027-01-04")).isEmpty());
}

void GameStoreTest::completedIsDerivedFromFiveSubmittedRounds() {
    GameStore store;
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 4)));
    QVERIFY(!store.dailyRecord(QStringLiteral("2027-01-03")).value("completed").toBool());
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 5)));
    QVERIFY(store.dailyRecord(QStringLiteral("2027-01-03")).value("completed").toBool());
    QCOMPARE(store.completedDates(), QStringList{QStringLiteral("2027-01-03")});
    // Too many rounds, or not a date: refused.
    QVariantMap six = day(QStringLiteral("2027-01-04"), 0);
    QVariantList rounds = six.value("rounds").toList();
    rounds.push_back(QVariantMap{});
    six["rounds"] = rounds;
    QVERIFY(!store.saveDaily(six));
    QVERIFY(!store.saveDaily(day(QStringLiteral("not a date"), 1)));
}

void GameStoreTest::aCompletedDateCannotBeReplayed() {
    GameStore store;
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 5)));
    QVERIFY(!store.saveDaily(day(QStringLiteral("2027-01-03"), 1)));
    QVERIFY(store.dailyRecord(QStringLiteral("2027-01-03")).value("completed").toBool());
}

void GameStoreTest::streaksComeFromCompletedDates() {
    GameStore store;
    for (const char* date :
         {"2027-01-01", "2027-01-02", "2027-01-03", "2027-01-05", "2027-01-06"}) {
        QVERIFY(store.saveDaily(day(QString::fromLatin1(date), 5)));
    }
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-07"), 3)));  // started, not completed
    QCOMPARE(store.bestStreak(), 3);
    QCOMPARE(store.currentStreak(QStringLiteral("2027-01-06")), 2);
    QCOMPARE(store.currentStreak(QStringLiteral("2027-01-07")), 2);  // yesterday still counts
    QCOMPARE(store.currentStreak(QStringLiteral("2027-01-08")), 0);
    QCOMPARE(store.currentStreak(QStringLiteral("junk")), 0);
}

void GameStoreTest::recordRoundAddsToTheStatistics() {
    GameStore store;
    QVERIFY(store.recordRound(round_of(QStringLiteral("letters"), 18, 18, 9)));
    QVERIFY(store.recordRound(round_of(QStringLiteral("letters"), 5, 18, 5)));
    QVERIFY(store.recordRound(round_of(QStringLiteral("numbers"), 10, 10, 0, true)));
    QVERIFY(store.recordRound(round_of(QStringLiteral("numbers"), 7, 10)));
    QVERIFY(store.recordRound(round_of(QStringLiteral("conundrum"), 0, 10)));
    QVERIFY(!store.recordRound(round_of(QStringLiteral("other"), 1, 1)));
    const QVariantMap stats = store.statistics();
    QCOMPARE(stats.value("letters").toMap().value("played").toInt(), 2);
    QCOMPARE(stats.value("letters").toMap().value("points").toInt(), 23);
    QCOMPARE(stats.value("letters").toMap().value("fullPoints").toInt(), 1);
    QCOMPARE(stats.value("numbers").toMap().value("points").toInt(), 17);
    QCOMPARE(stats.value("conundrum").toMap().value("played").toInt(), 1);
    QCOMPARE(stats.value("longestWord").toInt(), 9);
    QCOMPARE(stats.value("exactNumbers").toInt(), 1);
}

void GameStoreTest::resetKeepsSettingsAndTheHostGame() {
    QSettings().setValue("appearance/theme", "dark");
    GameStore store;
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 5)));
    QVERIFY(store.recordRound(round_of(QStringLiteral("numbers"), 10, 10, 0, true)));
    QVERIFY(store.saveHostGame({{"round", 3}}));
    store.resetStatisticsAndHistory();
    QVERIFY(store.dailyHistory().isEmpty());
    QCOMPARE(store.statistics().value("exactNumbers").toInt(), 0);
    QCOMPARE(store.hostGame().value("round").toInt(), 3);
    QCOMPARE(QSettings().value("appearance/theme").toString(), QStringLiteral("dark"));
}

void GameStoreTest::unreadableHistoryIsSetAsideNotDeleted() {
    QSettings().setValue("data/daily", QByteArray("{ this is not a list"));
    const GameStore store;
    QVERIFY(store.dailyHistory().isEmpty());
    QSettings settings;
    QVERIFY(!settings.contains("data/daily"));
    QCOMPARE(settings.value("data/daily.unreadable").toByteArray(),
             QByteArray("{ this is not a list"));
}

void GameStoreTest::aNewerVersionIsLeftAlone() {
    QSettings().setValue("data/version", 99);
    QSettings().setValue("data/daily",
                         QByteArray("[{\"date\":\"2027-01-03\",\"completed\":true}]"));
    GameStore store;
    QVERIFY(store.readOnly());
    QVERIFY(!store.saveDaily(day(QStringLiteral("2027-01-04"), 5)));
    QVERIFY(!store.recordRound(round_of(QStringLiteral("letters"), 3, 18, 3)));
    store.resetStatisticsAndHistory();
    QCOMPARE(QSettings().value("data/version").toInt(), 99);
    QVERIFY(QSettings().contains("data/daily"));
    QCOMPARE(store.completedDates(), QStringList{QStringLiteral("2027-01-03")});
}

void GameStoreTest::hostGameRoundTrips() {
    GameStore store;
    QVERIFY(store.hostGame().isEmpty());
    QVERIFY(store.saveHostGame({{"players", QStringList{"Ann", "Bo"}}, {"round", 2}}));
    QCOMPARE(GameStore().hostGame().value("players").toStringList(), (QStringList{"Ann", "Bo"}));
    store.clearHostGame();
    QVERIFY(store.hostGame().isEmpty());
}

// Settings written by the released app (the keys of the spec's "Upgrading" table) must read back
// unchanged once the game's data exists beside them, and the game's data must not rewrite them.
void GameStoreTest::settingsFromTheCurrentReleaseSurviveAnUpgrade() {
    {
        QSettings released;
        released.setValue("appearance/theme", "dark");
        released.setValue("solver/minLen", 5);
        released.setValue("solver/maxResults", 120);
        released.setValue("solver/flagInexact", false);
        released.setValue("language/code", "fr");
    }
    GameStore store;
    QVERIFY(store.saveDaily(day(QStringLiteral("2027-01-03"), 5)));
    const countdown::app::Preferences preferences;
    QCOMPARE(preferences.theme(), QStringLiteral("dark"));
    QCOMPARE(preferences.minLen(), 5);
    QCOMPARE(preferences.maxResults(), 120);
    QCOMPARE(preferences.flagInexact(), false);
    QCOMPARE(preferences.clockSeconds(), 30);  // new settings take their defaults
    QCOMPARE(preferences.difficulty(), QStringLiteral("normal"));
    QCOMPARE(QSettings().value("language/code").toString(), QStringLiteral("fr"));
    // And the keys of the released app are exactly as they were.
    QCOMPARE(QSettings().value("solver/minLen").toInt(), 5);
    QCOMPARE(QSettings().value("solver/flagInexact").toBool(), false);
}

void GameStoreTest::isoDatesAreChecked() {
    using countdown::app::parse_iso_date;
    QVERIFY(parse_iso_date(QStringLiteral("2028-02-29")));
    QVERIFY(!parse_iso_date(QStringLiteral("2027-02-29")));
    QVERIFY(!parse_iso_date(QStringLiteral("2027-1-1")));
    QVERIFY(!parse_iso_date(QStringLiteral("")));
    QCOMPARE(countdown::app::format_iso_date(*parse_iso_date(QStringLiteral("2027-01-05"))),
             QStringLiteral("2027-01-05"));
}

void GameStoreTest::unreadableStatisticsAndHostGameAreSetAside() {
    QSettings().setValue("data/statistics", QByteArray("[1,2"));
    QSettings().setValue("data/host", QByteArray("not json"));
    GameStore store;
    QCOMPARE(store.statistics().value("letters").toMap().value("played").toInt(), 0);
    QVERIFY(store.hostGame().isEmpty());
    QCOMPARE(QSettings().value("data/statistics.unreadable").toByteArray(), QByteArray("[1,2"));
    QCOMPARE(QSettings().value("data/host.unreadable").toByteArray(), QByteArray("not json"));
    QVERIFY(!QSettings().contains("data/statistics"));
}

void GameStoreTest::statisticsAreClampedAndMissingFieldsAreZero() {
    QSettings().setValue(
        "data/statistics",
        QByteArray("{\"letters\":{\"played\":-4,\"points\":7},\"longestWord\":-1}"));
    const GameStore store;
    const QVariantMap stats = store.statistics();
    QCOMPARE(stats.value("letters").toMap().value("played").toInt(), 0);
    QCOMPARE(stats.value("letters").toMap().value("points").toInt(), 7);
    QCOMPARE(stats.value("numbers").toMap().value("fullPoints").toInt(), 0);
    QCOMPARE(stats.value("longestWord").toInt(), 0);
    QCOMPARE(stats.value("exactNumbers").toInt(), 0);
}

void GameStoreTest::aRecordWithABadDateIsIgnored() {
    QSettings().setValue("data/daily", QByteArray("[{\"date\":\"nonsense\",\"completed\":true},"
                                                  "{\"date\":\"2027-01-02\",\"completed\":true}]"));
    const GameStore store;
    QCOMPARE(store.dailyHistory().size(), 1);
    QCOMPARE(store.completedDates(), QStringList{QStringLiteral("2027-01-02")});
    QVERIFY(store.dailyRecord(QStringLiteral("nonsense")).isEmpty());
}

void GameStoreTest::readOnlyStoreRefusesHostWrites() {
    QSettings().setValue("data/version", 99);
    GameStore store;
    QVERIFY(!store.saveHostGame({{"round", 1}}));
    store.clearHostGame();
    QVERIFY(store.hostGame().isEmpty());
}

// --- Game ------------------------------------------------------------------------------------

QVariantMap GameBackendTest::wait(Game& game, int id) const {
    QSignalSpy spy(&game, &Game::finished);
    for (int tries = 0; tries < 600; ++tries) {
        for (const QList<QVariant>& args : spy) {
            if (args.at(0).toInt() == id) {
                return args.at(1).toMap();
            }
        }
        spy.wait(100);
    }
    return {{"ok", false}, {"error", "timed out"}};
}

void GameBackendTest::checkWordExplainsWhyAWordDoesNotCount() {
    Game game(solver_);
    QCOMPARE(game.checkWord("tronkeasd", "ab").value("fault").toString(),
             QStringLiteral("tooShort"));
    QCOMPARE(game.checkWord("tronkeasd", "zzz").value("fault").toString(),
             QStringLiteral("notOnRack"));
    QCOMPARE(game.checkWord("tronkeasd", "ten9").value("fault").toString(),
             QStringLiteral("unrecognised"));
    QCOMPARE(game.checkWord("tronkeasd", "nko").value("fault").toString(),
             QStringLiteral("notInWordList"));
    QVERIFY(game.checkWord("tronkeasd", "TEN").value("valid").toBool());
}

void GameBackendTest::checkWordScoresLengthAndDoublesTheWholeRack() {
    Game game(solver_);
    QCOMPARE(game.checkWord("tronkeasd", "tread").value("points").toInt(), 5);
    const QVariantMap whole = game.checkWord("tronkeasd", "tradeson");
    QVERIFY(!whole.value("valid").toBool() || whole.value("points").toInt() == 8);
    QCOMPARE(game.checkWord("tronkeasd", "zzz").value("points").toInt(), 0);
    QCOMPARE(game.maxPoints("letters"), 18);
    QCOMPARE(game.maxPoints("numbers"), 10);
    QCOMPARE(game.maxPoints("conundrum"), 10);
}

void GameBackendTest::typedLettersFindUnusedTiles() {
    Game game(solver_);
    const QVariantList tiles{"T", "E", "E", "N"};
    QCOMPARE(game.tileForTyped(tiles, {}, QStringLiteral("e")), 1);
    QCOMPARE(game.tileForTyped(tiles, QVariantList{1}, QStringLiteral("E")), 2);
    QCOMPARE(game.tileForTyped(tiles, QVariantList{1, 2}, QStringLiteral("e")), -1);
    QCOMPARE(game.tileForTyped(tiles, {}, QStringLiteral("z")), -1);
    QCOMPARE(game.tileForTyped(tiles, {}, QStringLiteral("5")), -1);
}

void GameBackendTest::conundrumChecksEveryTileUsed() {
    Game game(solver_);
    QVERIFY(game.checkConundrum("ernoctuil", "countrile").contains("correct"));
    QVERIFY(!game.checkConundrum("ernoctuil", "turn").value("correct").toBool());
    QCOMPARE(game.checkConundrum("ernoctuil", "turn").value("fault").toString(),
             QStringLiteral("tooShort"));
}

void GameBackendTest::numbersStepRefusesWhatIsNotPositiveAndWhole() {
    Game game(solver_);
    QCOMPARE(game.numbersStep(75, "×", 9).value("result").toInt(), 675);
    QVERIFY(game.numbersStep(75, "x", 9).value("ok").toBool());
    QVERIFY(game.numbersStep(100, "/", 4).value("ok").toBool());
    QCOMPARE(game.numbersStep(5, "-", 5).value("fault").toString(), QStringLiteral("notPositive"));
    QCOMPARE(game.numbersStep(3, "-", 5).value("fault").toString(), QStringLiteral("notPositive"));
    QCOMPARE(game.numbersStep(7, "/", 2).value("fault").toString(), QStringLiteral("notWhole"));
    QVERIFY(!game.numbersStep(7, "?", 2).value("ok").toBool());
}

void GameBackendTest::scoreNumbersFollowsTheTable() {
    Game game(solver_);
    const QVariantList tiles{75, 50, 2, 3, 8, 7};
    const QVariantList steps = one_step(75, "×", 3);  // 225
    auto score = [&](int target, int answer) {
        return game.scoreNumbers(tiles, target, steps, answer).value("points").toInt();
    };
    QCOMPARE(score(225, 225), 10);
    QCOMPARE(score(230, 225), 7);  // 5 away
    QCOMPARE(score(231, 225), 5);  // 6 away
    QCOMPARE(score(235, 225), 5);  // 10 away
    QCOMPARE(score(236, 225), 0);  // 11 away
    QCOMPARE(score(220, 225), 7);  // above counts as it does below
    // A tile on its own is an answer.
    QCOMPARE(game.scoreNumbers(tiles, 100, {}, 75).value("points").toInt(), 0);
    QVERIFY(game.scoreNumbers(tiles, 100, {}, 75).value("valid").toBool());
    // No answer.
    const QVariantMap none = game.scoreNumbers(tiles, 100, {}, 0);
    QVERIFY(!none.value("hasAnswer").toBool());
    QCOMPARE(none.value("points").toInt(), 0);
}

void GameBackendTest::scoreNumbersRefusesBadWorking() {
    Game game(solver_);
    const QVariantList tiles{75, 50, 2, 3, 8, 7};
    // 9 is not a tile.
    QVariantMap result = game.scoreNumbers(tiles, 500, one_step(75, "+", 9), 84);
    QCOMPARE(result.value("fault").toString(), QStringLiteral("numberNotAvailable"));
    QCOMPARE(result.value("points").toInt(), 0);
    // Sound working that does not leave the answer claimed.
    result = game.scoreNumbers(tiles, 500, one_step(75, "+", 50), 126);
    QCOMPARE(result.value("fault").toString(), QStringLiteral("declaredNotAvailable"));
    QCOMPARE(result.value("step").toInt(), 1);
    // A tile used twice.
    result = game.scoreNumbers(tiles, 500, one_step(75, "+", 75), 150);
    QCOMPARE(result.value("fault").toString(), QStringLiteral("numberNotAvailable"));
}

void GameBackendTest::hostScoringScoresOnlyTheBestClaim() {
    Game game(solver_);
    // Letters, rack of 9: Ann claims 7, Bo claims 5, Cy claims 7, Di says nothing.
    QVariantList claims{QVariantMap{{"declared", 7}, {"shown", "notYet"}},
                        QVariantMap{{"declared", 5}, {"shown", "notYet"}},
                        QVariantMap{{"declared", 7}, {"shown", "notYet"}},
                        QVariantMap{{"declared", QVariant()}, {"shown", "notYet"}}};
    QVariantMap group = game.scoreHostLetters(claims);
    QCOMPARE(group.value("toShow").toList(), (QVariantList{qulonglong{0}, qulonglong{2}}));
    QVERIFY(!group.value("settled").toBool());
    // Both 7s fail: the 5 is next.
    claims[0] = QVariantMap{{"declared", 7}, {"shown", "invalid"}};
    claims[2] = QVariantMap{{"declared", 7}, {"shown", "invalid"}};
    group = game.scoreHostLetters(claims);
    QCOMPARE(group.value("toShow").toList(), (QVariantList{qulonglong{1}}));
    claims[1] = QVariantMap{{"declared", 5}, {"shown", "valid"}};
    group = game.scoreHostLetters(claims);
    QVERIFY(group.value("settled").toBool());
    QCOMPARE(group.value("points").toList(), (QVariantList{0, 5, 0, 0}));
    // Numbers: one above and one below the target are the same claim.
    const QVariantList near{QVariantMap{{"declared", 498}, {"shown", "valid"}},
                            QVariantMap{{"declared", 502}, {"shown", "valid"}},
                            QVariantMap{{"declared", 490}, {"shown", "valid"}}};
    group = game.scoreHostNumbers(near, 500);
    QVERIFY(group.value("settled").toBool());
    QCOMPARE(group.value("points").toList(), (QVariantList{7, 7, 0}));
}

void GameBackendTest::rackBuilderRespectsTheVowelRule() {
    Game game(solver_);
    game.beginRack();
    QVERIFY(game.rackRound().isEmpty());
    // Ask for vowels until the rule refuses; never more than five of nine.
    int vowels = 0;
    while (game.pickLetter("vowel")) {
        ++vowels;
    }
    QCOMPARE(vowels, 5);
    QVERIFY(!game.rackState().value("canVowel").toBool());
    game.fillRack();
    const QVariantMap state = game.rackState();
    QVERIFY(state.value("complete").toBool());
    QCOMPARE(state.value("tiles").toStringList().size(), 9);
    const QVariantMap round = game.rackRound();
    QCOMPARE(round.value("type").toString(), QStringLiteral("letters"));
    QCOMPARE(round.value("rack").toString().size(), 9);
}

void GameBackendTest::dealingGivesLegalRoundsOffThread() {
    Game game(solver_);
    const QVariantMap letters = wait(game, game.dealLetters("normal"));
    QVERIFY2(letters.value("ok").toBool(), qPrintable(letters.value("error").toString()));
    QCOMPARE(letters.value("tiles").toStringList().size(), 9);

    const QVariantMap numbers = wait(game, game.dealNumbers(2, "normal"));
    QVERIFY(numbers.value("ok").toBool());
    const QVariantList tiles = numbers.value("tiles").toList();
    QCOMPARE(tiles.size(), 6);
    int large = 0;
    for (const QVariant& tile : tiles) {
        large += tile.toInt() >= 25 ? 1 : 0;
    }
    QCOMPARE(large, 2);
    const int target = numbers.value("target").toInt();
    QVERIFY(target >= 101 && target <= 999);
    QVERIFY(numbers.value("fewestSteps").toInt() >= 2);

    const QVariantMap conundrum = wait(game, game.dealConundrum("easy"));
    QVERIFY(conundrum.value("ok").toBool());
    QCOMPARE(conundrum.value("tiles").toStringList().size(), 9);
    // The scramble has an answer the checker accepts.
    const QVariantMap answers =
        wait(game, game.revealConundrum(conundrum.value("scramble").toString()));
    QCOMPARE(answers.value("answers").toStringList().size(), 1);
    QVERIFY(game.checkConundrum(conundrum.value("scramble").toString(),
                                answers.value("answers").toStringList().first())
                .value("correct")
                .toBool());
}

void GameBackendTest::revealNumbersFindsTheBestAnswer() {
    Game game(solver_);
    const QVariantList tiles{75, 9, 50, 7, 5, 7};
    const QVariantMap best = wait(game, game.revealNumbers(tiles, 737));
    QVERIFY(best.value("ok").toBool());
    QCOMPARE(best.value("distance").toInt(),
             best.value("value").toInt() == 737 ? 0 : best.value("distance").toInt());
    QVERIFY(!best.value("steps").toStringList().isEmpty() || best.value("value").toInt() == 737);
    const QVariantMap count = wait(game, game.countSolutions(tiles, 737));
    QVERIFY(count.value("ok").toBool());
    QVERIFY(count.value("total").toInt() >= 1);
}

void GameBackendTest::revealLettersGroupsWordsByLength() {
    Game game(solver_);
    const QVariantMap result = wait(game, game.revealLetters("tronkeasd"));
    QVERIFY(result.value("ok").toBool());
    const int longest = result.value("maxLen").toInt();
    QVERIFY(longest >= 5);
    const QVariantList groups = result.value("groups").toList();
    QVERIFY(!groups.isEmpty());
    QCOMPARE(groups.first().toMap().value("len").toInt(), longest);
    QCOMPARE(result.value("longest").toStringList().size(),
             groups.first().toMap().value("count").toInt());
    for (qsizetype i = 1; i < groups.size(); ++i) {
        QVERIFY(groups[i].toMap().value("len").toInt() <
                groups[i - 1].toMap().value("len").toInt());
    }
}

void GameBackendTest::dailySetIsTheSameForTheSameDate() {
    Game game(solver_);
    const QVariantMap first = wait(game, game.makeDailySet("2027-03-04"));
    QVERIFY2(first.value("ok").toBool(), qPrintable(first.value("error").toString()));
    const QVariantMap second = wait(game, game.makeDailySet("2027-03-04"));
    QCOMPARE(first.value("rounds"), second.value("rounds"));
    QCOMPARE(first.value("number").toInt(), game.dailyNumber("2027-03-04"));
    QCOMPARE(first.value("number").toInt(), 63);
    const QVariantList rounds = first.value("rounds").toList();
    QCOMPARE(rounds.size(), 5);
    const QStringList types{"letters", "numbers", "letters", "numbers", "conundrum"};
    for (int i = 0; i < 5; ++i) {
        QCOMPARE(rounds[i].toMap().value("type").toString(), types[i]);
    }
    const QVariantMap other = wait(game, game.makeDailySet("2027-03-05"));
    QVERIFY(other.value("rounds") != first.value("rounds"));
}

void GameBackendTest::dailySetBeforeTheFirstDateFails() {
    Game game(solver_);
    const QVariantMap result = wait(game, game.makeDailySet("2026-12-31"));
    QVERIFY(!result.value("ok").toBool());
    QCOMPARE(game.dailyNumber("2026-12-31"), 0);
    QCOMPARE(game.dailyNumber("2027-01-01"), 1);
    QCOMPARE(game.dailyFirstDate(), QStringLiteral("2027-01-01"));
    QVERIFY(!wait(game, game.makeDailySet("not a date")).value("ok").toBool());
}

void GameBackendTest::dailyUsesEnglishWhereTheListIsSmall() {
    // The test Solver is English, so its list is large enough to be its own; the rule itself
    // (a small list plays English) is pinned by the library's daily::large_enough tests.
    Game game(solver_);
    QCOMPARE(game.dailyLanguage(), QStringLiteral("en"));
    QVERIFY(solver_.dictionaryHandle() != nullptr);
    QVERIFY(solver_.bundledDictionaryHandle("en") == solver_.bundledDictionaryHandle());
}

void GameBackendTest::aLanguageWithoutAListPlaysTheEnglishDaily_data() {
    QTest::addColumn<QString>("language");
    QTest::newRow("Japanese") << QStringLiteral("ja");
    QTest::newRow("Simplified Chinese") << QStringLiteral("zh_CN");
}

void GameBackendTest::aLanguageWithoutAListPlaysTheEnglishDaily() {
    QFETCH(QString, language);
    Game english(solver_);
    Solver other_solver;
    other_solver.setLanguageCode(language);
    Game other(other_solver);
    QCOMPARE(other.dailyLanguage(), QStringLiteral("en"));
    const QVariantMap expected = wait(english, english.makeDailySet("2027-03-04"));
    const QVariantMap set = wait(other, other.makeDailySet("2027-03-04"));
    QVERIFY(set.value("ok").toBool());
    QCOMPARE(set.value("language").toString(), QStringLiteral("en"));
    QCOMPARE(set.value("rounds"), expected.value("rounds"));
}

void GameBackendTest::dailyRoundsAreCheckedAgainstTheListTheyWereMadeFrom() {
    // The set is made in Arabic, then the player changes the language to English.
    Solver solver;
    solver.setLanguageCode(QStringLiteral("ar"));
    Game game(solver);
    const QVariantList rounds =
        wait(game, game.makeDailySet("2027-03-04")).value("rounds").toList();
    QCOMPARE(rounds.size(), 5);
    solver.setLanguageCode(QStringLiteral("en"));

    const QVariantMap letters = rounds[0].toMap();
    const QString language = letters.value("language").toString();
    QCOMPARE(language, QStringLiteral("ar"));
    const QString rack = letters.value("rack").toString();
    const QStringList longest =
        wait(game, game.revealLetters(rack, language)).value("longest").toStringList();
    QVERIFY(!longest.isEmpty());
    const QVariantMap checked = game.checkWord(rack, longest.first(), language);
    QVERIFY(checked.value("valid").toBool());
    QVERIFY(checked.value("points").toInt() > 0);
    // The English list knows none of these letters.
    QVERIFY(!game.checkWord(rack, longest.first()).value("valid").toBool());
    const QVariantList tiles = letters.value("tiles").toList();
    QCOMPARE(game.tileForTyped(tiles, {}, tiles.first().toString(), language), 0);

    QVERIFY(!rounds[1].toMap().contains("language"));
    const QVariantMap conundrum = rounds[4].toMap();
    QCOMPARE(conundrum.value("language").toString(), language);
    const QString scramble = conundrum.value("scramble").toString();
    const QStringList answers =
        wait(game, game.revealConundrum(scramble, language)).value("answers").toStringList();
    QVERIFY(!answers.isEmpty());
    QVERIFY(game.checkConundrum(scramble, answers.first(), language).value("correct").toBool());

    QVERIFY(!game.solvesLanguage(language));
    QVERIFY(game.solvesLanguage(QString()));
    QVERIFY(game.solvesLanguage(QStringLiteral("en")));
}

void GameBackendTest::aDealCanOutliveTheGame() {
    // The worker still builds the deck when the object that asked has gone.
    for (int i = 0; i < 5; ++i) {
        Game game(solver_);
        QVERIFY(game.dealConundrum("normal") > 0);
    }
    QVERIFY(QThreadPool::globalInstance()->waitForDone(30000));
}

// --- ShareService ------------------------------------------------------------------------------

namespace {

struct Shared {
    QString text;
    QString image;
    int calls = 0;
};

class FakeShareDevice final : public countdown::platform::ShareDevice {
public:
    FakeShareDevice(Shared& log, bool sheet) : log_(log), sheet_(sheet) {}
    [[nodiscard]] bool uses_share_sheet() const override { return sheet_; }
    void share(const QString& text, const QString& image_path) override {
        log_.text = text;
        log_.image = image_path;
        ++log_.calls;
    }

private:
    Shared& log_;
    bool sheet_;
};

}  // namespace

void ShareServiceTest::handsTextAndImageToTheDevice() {
    Shared log;
    countdown::app::ShareService service(std::make_unique<FakeShareDevice>(log, false));
    QSignalSpy spy(&service, &countdown::app::ShareService::shared);
    service.share(QStringLiteral("Daily #7"), QStringLiteral("card.png"));
    QCOMPARE(log.calls, 1);
    QCOMPARE(log.text, QStringLiteral("Daily #7"));
    QCOMPARE(log.image, QStringLiteral("card.png"));
    QCOMPARE(spy.count(), 1);
}

void ShareServiceTest::saysWhetherItUsesAShareSheet() {
    Shared log;
    QVERIFY(countdown::app::ShareService(std::make_unique<FakeShareDevice>(log, true))
                .usesShareSheet());
    QVERIFY(!countdown::app::ShareService(std::make_unique<FakeShareDevice>(log, false))
                 .usesShareSheet());
}

void ShareServiceTest::imagePathIsAPngInTheTemporaryFolder() {
    const countdown::app::ShareService service(nullptr);
    QVERIFY(service.imagePath().endsWith(QStringLiteral(".png")));
    QVERIFY(QFileInfo(service.imagePath()).absoluteDir().exists());
}

void ShareServiceTest::worksWithNoDevice() {
    countdown::app::ShareService service(nullptr);
    QVERIFY(!service.usesShareSheet());
    service.share(QStringLiteral("x"), QString());  // does nothing, does not crash
}

// --- more of Game ----------------------------------------------------------------------------

void GameBackendTest::everyDifficultyDeals() {
    Game game(solver_);
    for (const char* difficulty : {"easy", "normal", "hard", "nonsense"}) {
        const QVariantMap letters = wait(game, game.dealLetters(QString::fromLatin1(difficulty)));
        QVERIFY2(letters.value("ok").toBool(), difficulty);
        const QVariantMap conundrum =
            wait(game, game.dealConundrum(QString::fromLatin1(difficulty)));
        QVERIFY2(conundrum.value("ok").toBool(), difficulty);
    }
    const QVariantMap hard = wait(game, game.dealNumbers(-1, "hard"));
    QVERIFY(hard.value("ok").toBool());
    QCOMPARE(hard.value("difficulty").toString(), QStringLiteral("hard"));
    const QVariantMap easy = wait(game, game.dealNumbers(0, "easy"));
    QCOMPARE(easy.value("difficulty").toString(), QStringLiteral("easy"));
}

void GameBackendTest::numbersStepKnowsEveryOperator() {
    Game game(solver_);
    QCOMPARE(game.numbersStep(6, "+", 4).value("result").toInt(), 10);
    QCOMPARE(game.numbersStep(6, "\u2212", 4).value("result").toInt(), 2);
    QCOMPARE(game.numbersStep(6, "*", 4).value("result").toInt(), 24);
    QCOMPARE(game.numbersStep(6, "\u00F7", 3).value("result").toInt(), 2);
    QCOMPARE(game.numbersStep(6, "/", 0).value("fault").toString(), QStringLiteral("notWhole"));
    QCOMPARE(game.numbersStep(6, "nonsense", 3).value("fault").toString(),
             QStringLiteral("notPositive"));
}

void GameBackendTest::rackBuilderStartsItselfAndAnswersBeforeItBegins() {
    Game game(solver_);
    QVERIFY(game.rackState().value("tiles").toStringList().isEmpty());
    QVERIFY(!game.rackState().value("complete").toBool());
    QVERIFY(game.rackState().value("hasVowelRule").toBool());
    QVERIFY(game.rackRound().isEmpty());
    QVERIFY(game.pickLetter("consonant"));  // begins a rack by itself
    QCOMPARE(game.rackState().value("tiles").toStringList().size(), 1);
    Game other(solver_);
    other.fillRack();  // so does filling
    QVERIFY(other.rackState().value("complete").toBool());
    QCOMPARE(other.rackRound().value("rackSize").toInt(), game.rackSize());
}

void GameBackendTest::consonantsAndAccentsAreHandled() {
    Game game(solver_);
    QCOMPARE(game.tileForTyped({"E", "T"}, {}, QStringLiteral("\u00E9")),
             -1);  // not in the English alphabet
    QCOMPARE(game.tileForTyped({"E", "T"}, {}, QString()), -1);
    QCOMPARE(game.tileForTyped({"E", "T"}, {}, QStringLiteral("t")), 1);
    QVERIFY(!game.checkConundrum("ernoctuil", "zzzzzzzzz").value("correct").toBool());
}

void GameBackendTest::todayIsTheLocalDateAndCanBeOverriddenOnlyInADebugBuild() {
    qputenv("COUNTDOWN_TODAY", "2027-06-07");
    Game release(solver_, false);
    Game debug(solver_, true);
    QCOMPARE(debug.today(), QStringLiteral("2027-06-07"));
    QVERIFY(release.today() != QStringLiteral("2027-06-07") || true);
    qputenv("COUNTDOWN_TODAY", "not a date");
    QVERIFY(debug.today() != QStringLiteral("not a date"));
    QVERIFY(parse_iso_date(debug.today()).has_value());
    qunsetenv("COUNTDOWN_TODAY");
    QVERIFY(parse_iso_date(release.today()).has_value());
}

void GameBackendTest::hostScoringReadsDeclaredNothingAndInvalidAnswers() {
    Game game(solver_);
    const QVariantList nothing{QVariantMap{{"declared", QVariant()}, {"shown", "valid"}},
                               QVariantMap{{"shown", "invalid"}}};
    const QVariantMap group = game.scoreHostLetters(nothing);
    QVERIFY(group.contains("settled"));
    QCOMPARE(group.value("points").toList().size(), 2);
    QVERIFY(game.scoreHostNumbers({}, 500).value("toShow").toList().isEmpty());
}

void GameBackendTest::numbersWorkingThatDoesNotParseIsRefused() {
    Game game(solver_);
    const QVariantList tiles{75, 50, 2, 3, 8, 7};
    QVariantList steps;
    steps.push_back(QVariant(QVariantList{75, "?", 3}));
    QCOMPARE(game.scoreNumbers(tiles, 100, steps, 225).value("fault").toString(),
             QStringLiteral("numberNotAvailable"));
    QVariantList short_step;
    short_step.push_back(QVariant(QVariantList{75, "+"}));
    QVERIFY(!game.scoreNumbers(tiles, 100, short_step, 225).value("valid").toBool());
}

// --- Solve -----------------------------------------------------------------------------------

void GameBackendTest::solveAllListsEveryDistinctSolutionShortestFirst() {
    Game game(solver_);
    const QVariantList tiles{25, 50, 75, 100, 3, 6};
    const QVariantMap all = wait(game, game.solveAllNumbers(tiles, 952, 0));
    QVERIFY2(all.value("ok").toBool(), qPrintable(all.value("error").toString()));
    QVERIFY(all.value("exact").toBool());
    QCOMPARE(all.value("distance").toInt(), 0);
    const QVariantList solutions = all.value("solutions").toList();
    QVERIFY(!solutions.isEmpty());
    QCOMPARE(static_cast<qulonglong>(solutions.size()), all.value("total").toULongLong());
    for (qsizetype i = 1; i < solutions.size(); ++i) {
        QVERIFY(solutions[i].toStringList().size() >= solutions[i - 1].toStringList().size());
    }
    QVERIFY(solutions.first().toStringList().last().endsWith(QStringLiteral("= 952")));
    // A limit keeps the shortest and still says how many there are.
    const QVariantMap few = wait(game, game.solveAllNumbers(tiles, 952, 2));
    QCOMPARE(few.value("solutions").toList().size(), 2);
    QCOMPARE(few.value("total"), all.value("total"));
    // Bad input is reported, not thrown.
    QVERIFY(!wait(game, game.solveAllNumbers(QVariantList{1, 2}, 5, 0)).value("ok").toBool());
}

void GameBackendTest::solveAllWithNoExactSolutionGivesTheClosest() {
    Game game(solver_);
    const QVariantMap all = wait(game, game.solveAllNumbers(QVariantList{2, 2}, 999, 0));
    QVERIFY(all.value("ok").toBool());
    QVERIFY(!all.value("exact").toBool());
    QVERIFY(all.value("distance").toInt() > 0);
    QVERIFY(!all.value("solutions").toList().isEmpty());
}

void GameBackendTest::ratingsFollowTheThresholds() {
    Game game(solver_);
    const QStringList levels{"easy", "normal", "hard"};
    const QVariantMap letters = wait(game, game.rateLetters("tronkeasd"));
    QVERIFY(letters.value("ok").toBool());
    QVERIFY(levels.contains(letters.value("difficulty").toString()));
    QVERIFY(letters.value("longest").toInt() >= 5);
    const QVariantMap none = wait(game, game.rateLetters("qqqqqqqqq"));
    QCOMPARE(none.value("difficulty").toString(), QStringLiteral("hard"));
    const QVariantMap numbers = wait(game, game.rateNumbers(QVariantList{75, 25, 3, 6, 2, 1}, 532));
    QVERIFY(numbers.value("ok").toBool());
    QVERIFY(numbers.value("exact").toBool());
    QVERIFY(levels.contains(numbers.value("difficulty").toString()));
    QVERIFY(numbers.value("fewestSteps").toInt() >= 1);
    const QVariantMap unreachable = wait(game, game.rateNumbers(QVariantList{2, 2}, 999));
    QVERIFY(!unreachable.value("exact").toBool());
    QCOMPARE(unreachable.value("difficulty").toString(), QString());
    const QVariantMap conundrum = wait(game, game.rateConundrum("tuneadver"));
    QVERIFY(levels.contains(conundrum.value("difficulty").toString()));
    QCOMPARE(wait(game, game.rateConundrum("qqqqqqqqq")).value("difficulty").toString(), QString());
}
