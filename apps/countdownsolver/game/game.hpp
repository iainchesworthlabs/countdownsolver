// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

#include <cstdint>
#include <functional>
#include <memory>
#include <mutex>

// Some library headers have a member called `slots`, which Qt's `slots` keyword macro breaks, so
// the engine's headers are included in game.cpp ahead of any Qt header and only declared here.
namespace countdown {
class ConundrumDeck;
class Random;
namespace letters {
class Dictionary;
class RackBuilder;
}  // namespace letters
}  // namespace countdown

namespace countdown::app {

class Solver;

// The game's QML-facing backend, installed as the context property `game`. It wraps the engine in
// countdown::solver for the four modes: dealing rounds, checking and scoring what a player enters,
// the Daily set, Host scoring, and the reveal. It keeps no game state of its own beyond the rack a
// player is choosing tile by tile; which round is under way, and the answers so far, belong to
// the screens (and to GameStore for what has to survive a restart).
//
// Rounds and results are plain maps that QML reads as objects:
//
//   letters    { type: "letters", rack, tiles: [..], rackSize, difficulty }
//   numbers    { type: "numbers", tiles: [..], target, fewestSteps, difficulty }
//   conundrum  { type: "conundrum", scramble, tiles: [..], difficulty }
//
// `rack` and `scramble` are lower case, as the engine checks them; `tiles` are the same letters as
// upper-case display glyphs, one per tile. Difficulty is "easy", "normal" or "hard".
//
// Anything that scans a word list or searches numbers runs off the interface thread through
// run_async() (see async/run_async.hpp): the call returns a request id at once and `finished`
// follows with that id and the result map, `{ ok: true, ... }` or `{ ok: false, error }`. In the
// browser build there is no second thread, so the work runs on the page's one thread just after the
// call returns and the page does not respond while it does; the screens show their "working" state
// first.
class Game : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool ready READ ready NOTIFY readyChanged)

public:
    // `debugBuild` lets the COUNTDOWN_TODAY environment variable stand in for today's date, so that
    // Daily can be exercised before its first date and on any day.
    explicit Game(Solver& solver, bool debugBuild = false, QObject* parent = nullptr);
    ~Game() override;

    [[nodiscard]] bool ready() const;

    // --- Dealing -----------------------------------------------------------------------------
    Q_INVOKABLE int dealLetters(const QString& difficulty);
    // `largeCount` 0 to 4, or -1 for "random".
    Q_INVOKABLE int dealNumbers(int largeCount, const QString& difficulty);
    Q_INVOKABLE int dealConundrum(const QString& difficulty);

    // Choosing a letters rack a tile at a time. One rack is under way at a time (Play and Host
    // never choose at once).
    Q_INVOKABLE void beginRack();
    Q_INVOKABLE bool pickLetter(const QString& kind);  // "vowel" or "consonant"
    Q_INVOKABLE void fillRack();
    // { tiles, size, canVowel, canConsonant, complete, hasVowelRule }
    Q_INVOKABLE QVariantMap rackState() const;
    // The finished rack as a letters round; empty until complete.
    Q_INVOKABLE QVariantMap rackRound() const;

    Q_INVOKABLE int rackSize() const;
    Q_INVOKABLE int maxPoints(const QString& type) const;

    // --- Checking and scoring ----------------------------------------------------------------
    // { valid, length, points, fault } where fault is "", "unrecognised", "tooShort", "notOnRack"
    // or "notInWordList".
    //
    // `language` here and in the reveals names the bundled list to use: a Daily round carries it
    // (see makeDailySet). Empty is the list in use, which can be the player's own.
    Q_INVOKABLE QVariantMap checkWord(const QString& rack, const QString& word,
                                      const QString& language = {}) const;
    // The index of the first tile in `tiles` not in `used` whose letter is `typed` once both are
    // folded, or -1: how a typed letter finds its tile (with or without accents where the language
    // folds them).
    Q_INVOKABLE int tileForTyped(const QVariantList& tiles, const QVariantList& used,
                                 const QString& typed, const QString& language = {}) const;
    // { correct, fault }
    Q_INVOKABLE QVariantMap checkConundrum(const QString& scramble, const QString& word,
                                           const QString& language = {}) const;
    // One step of working. `op` is + - × ÷ (also x * /). { ok, result, fault } where fault is "",
    // "notPositive", "notWhole" or "tooLarge".
    Q_INVOKABLE QVariantMap numbersStep(int lhs, const QString& op, int rhs) const;
    // Checks working and scores it. `steps` is [[lhs, op, rhs], ..]; `answer` is the number the
    // player gave, or 0 for none. { valid, hasAnswer, value, distance, points, fault, step } where
    // fault is "", "numberNotAvailable", "notPositive", "notWhole", "tooLarge" or
    // "declaredNotAvailable".
    Q_INVOKABLE QVariantMap scoreNumbers(const QVariantList& tiles, int target,
                                         const QVariantList& steps, int answer) const;

    // --- Revealing ---------------------------------------------------------------------------
    // The longest words and how many words there are of each length. Finished with
    // { longest: [..], maxLen, groups: [{ len, count, words: [..] }] }, longest group first.
    Q_INVOKABLE int revealLetters(const QString& rack, const QString& language = {});
    // The best answer to a numbers round: { value, distance, exact, steps: ["75 × 9 = 675", ..] }.
    Q_INVOKABLE int revealNumbers(const QVariantList& tiles, int target);
    // How many different ways reach the target (or the closest value): { total, distance }.
    Q_INVOKABLE int countSolutions(const QVariantList& tiles, int target);
    // Every answer to a conundrum, as the dictionary has them: { answers: [..] }.
    Q_INVOKABLE int revealConundrum(const QString& scramble, const QString& language = {});

    // --- Solve ---------------------------------------------------------------------------------
    // Every distinct way to reach `target` with `tiles` (or, if it cannot be reached, the closest
    // values), shortest first, at most `limit` of them: { solutions: [["75 × 9 = 675", ..], ..],
    // total, distance, exact }. Two solutions are the same if they differ only in the order the
    // same sum or product is worked in.
    Q_INVOKABLE int solveAllNumbers(const QVariantList& tiles, int target, int limit);
    // How hard a round is, "easy", "normal" or "hard", by the thresholds the game deals with:
    // letters { difficulty, longest, words }; numbers { difficulty, fewestSteps, exact } (exact
    // false when the tiles cannot make the target); conundrum { difficulty } ("" when the letters
    // make no word).
    Q_INVOKABLE int rateLetters(const QString& rack);
    Q_INVOKABLE int rateNumbers(const QVariantList& tiles, int target);
    Q_INVOKABLE int rateConundrum(const QString& scramble);

    // --- Host --------------------------------------------------------------------------------
    // `claims` is [{ declared: int or null, shown: "notYet"|"valid"|"invalid" }, ..]. Returns
    // { toShow: [index..], points: [..], settled }.
    Q_INVOKABLE QVariantMap scoreHostLetters(const QVariantList& claims) const;
    Q_INVOKABLE QVariantMap scoreHostNumbers(const QVariantList& claims, int target) const;

    // --- Daily -------------------------------------------------------------------------------
    // The player's local date as "YYYY-MM-DD".
    Q_INVOKABLE QString today() const;
    // The set's number, or 0 before the first set (see countdown::daily::kFirstDate).
    Q_INVOKABLE int dailyNumber(const QString& date) const;
    Q_INVOKABLE QString dailyFirstDate() const;
    // { number, date, language, version, rounds: [five round maps] }. The language is the
    // language the sets are made in, which is English until the display language's list is large
    // enough. The letters and conundrum rounds carry it too, as `language`.
    Q_INVOKABLE int makeDailySet(const QString& date);
    Q_INVOKABLE QString dailyLanguage() const;
    // Whether Solve, which uses the list in use, can take a round made in `language`.
    Q_INVOKABLE bool solvesLanguage(const QString& language) const;

signals:
    void finished(int id, const QVariantMap& result);
    void readyChanged();

private:
    [[nodiscard]] int submit(std::function<QVariantMap()> work);
    [[nodiscard]] std::shared_ptr<const letters::Dictionary> dictionaryFor(
        const QString& language) const;

    Solver& solver_;
    bool debug_build_;
    int next_id_ = 1;

    std::unique_ptr<letters::RackBuilder> builder_;
    std::unique_ptr<Random> builder_random_;

    // Building a deck reads the whole word list, so the last one is kept. Shared with the worker
    // threads, which can outlive this object.
    struct DeckCache {
        [[nodiscard]] std::shared_ptr<const ConundrumDeck> deckFor(
            const std::shared_ptr<const letters::Dictionary>& dictionary);

        std::mutex mutex;
        std::shared_ptr<const letters::Dictionary> dictionary;
        std::shared_ptr<const ConundrumDeck> deck;
    };
    std::shared_ptr<DeckCache> decks_ = std::make_shared<DeckCache>();
};

}  // namespace countdown::app
