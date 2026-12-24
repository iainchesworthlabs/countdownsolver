// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
// The engine's headers come first: see game.hpp.
#include <countdown/conundrum/check.hpp>
#include <countdown/conundrum/conundrum_game.hpp>
#include <countdown/daily.hpp>
#include <countdown/difficulty.hpp>
#include <countdown/letters/check.hpp>
#include <countdown/letters/draw.hpp>
#include <countdown/numbers/check.hpp>
#include <countdown/numbers/search.hpp>
#include <countdown/rounds.hpp>
#include <countdown/scoring.hpp>

#include "async/run_async.hpp"
#include "game/game.hpp"
#include "game/game_store.hpp"
#include "solver.hpp"

#include <QDate>
#include <QRandomGenerator>
#include <QStringList>

#include <algorithm>
#include <chrono>
#include <cstdlib>
#include <string>
#include <utility>
#include <vector>

namespace countdown::app {
namespace {

[[nodiscard]] Difficulty parse_difficulty(const QString& text) {
    if (text == QLatin1String("easy")) {
        return Difficulty::easy;
    }
    if (text == QLatin1String("hard")) {
        return Difficulty::hard;
    }
    return Difficulty::normal;
}

[[nodiscard]] QString difficulty_name(Difficulty difficulty) {
    switch (difficulty) {
        case Difficulty::easy:
            return QStringLiteral("easy");
        case Difficulty::hard:
            return QStringLiteral("hard");
        case Difficulty::normal:
            break;
    }
    return QStringLiteral("normal");
}

[[nodiscard]] QVariantMap failure(SolveError error) {
    QVariantMap result;
    result[QStringLiteral("ok")] = false;
    const auto text = to_string(error);
    result[QStringLiteral("error")] =
        QString::fromUtf8(text.data(), static_cast<qsizetype>(text.size()));
    result[QStringLiteral("cancelled")] = error == SolveError::cancelled;
    return result;
}

[[nodiscard]] QString from_utf8(const std::string& text) {
    return QString::fromUtf8(text.data(), static_cast<qsizetype>(text.size()));
}

// One upper-case display glyph per tile. A rack is a string of glyphs; each is one codepoint.
[[nodiscard]] QStringList tiles_of(const std::string& rack) {
    QStringList tiles;
    for (const char32_t codepoint : letters::decode_utf8(rack)) {
        tiles << QString::fromUcs4(&codepoint, 1).toUpper();
    }
    return tiles;
}

[[nodiscard]] QVariantMap letters_map(const std::string& rack, Difficulty difficulty,
                                      std::size_t rack_size) {
    QVariantMap round;
    round[QStringLiteral("ok")] = true;
    round[QStringLiteral("type")] = QStringLiteral("letters");
    round[QStringLiteral("rack")] = from_utf8(rack);
    round[QStringLiteral("tiles")] = tiles_of(rack);
    round[QStringLiteral("rackSize")] = static_cast<int>(rack_size);
    round[QStringLiteral("difficulty")] = difficulty_name(difficulty);
    return round;
}

[[nodiscard]] QVariantMap numbers_map(const NumbersRound& round) {
    QVariantList tiles;
    for (const int tile : round.tiles) {
        tiles.push_back(tile);
    }
    QVariantMap map;
    map[QStringLiteral("ok")] = true;
    map[QStringLiteral("type")] = QStringLiteral("numbers");
    map[QStringLiteral("tiles")] = tiles;
    map[QStringLiteral("target")] = round.target;
    map[QStringLiteral("fewestSteps")] = round.fewest_steps;
    map[QStringLiteral("difficulty")] = difficulty_name(round.difficulty);
    return map;
}

[[nodiscard]] QVariantMap conundrum_map(const ConundrumRound& round) {
    QVariantMap map;
    map[QStringLiteral("ok")] = true;
    map[QStringLiteral("type")] = QStringLiteral("conundrum");
    map[QStringLiteral("scramble")] = from_utf8(round.scramble);
    map[QStringLiteral("tiles")] = tiles_of(round.scramble);
    map[QStringLiteral("difficulty")] = difficulty_name(round.difficulty);
    return map;
}

[[nodiscard]] QString fault_name(letters::WordFault fault) {
    switch (fault) {
        case letters::WordFault::unrecognised_character:
            return QStringLiteral("unrecognised");
        case letters::WordFault::too_short:
            return QStringLiteral("tooShort");
        case letters::WordFault::not_on_rack:
            return QStringLiteral("notOnRack");
        case letters::WordFault::not_in_word_list:
            return QStringLiteral("notInWordList");
    }
    return QStringLiteral("notInWordList");
}

[[nodiscard]] QString fault_name(numbers::AnswerFault fault) {
    switch (fault) {
        case numbers::AnswerFault::number_not_available:
            return QStringLiteral("numberNotAvailable");
        case numbers::AnswerFault::result_not_positive:
            return QStringLiteral("notPositive");
        case numbers::AnswerFault::division_not_exact:
            return QStringLiteral("notWhole");
        case numbers::AnswerFault::result_too_large:
            return QStringLiteral("tooLarge");
        case numbers::AnswerFault::declared_not_available:
            return QStringLiteral("declaredNotAvailable");
    }
    return QStringLiteral("numberNotAvailable");
}

[[nodiscard]] std::optional<numbers::Op> parse_op(const QString& text) {
    if (text == QLatin1String("+")) {
        return numbers::Op::add;
    }
    if (text == QLatin1String("-") || text == QString(QChar(0x2212))) {
        return numbers::Op::subtract;
    }
    if (text == QLatin1String("x") || text == QLatin1String("*") ||
        text == QString(QChar(0x00D7))) {
        return numbers::Op::multiply;
    }
    if (text == QLatin1String("/") || text == QString(QChar(0x00F7))) {
        return numbers::Op::divide;
    }
    return std::nullopt;
}

[[nodiscard]] QString op_symbol(numbers::Op op) {
    switch (op) {
        case numbers::Op::add:
            return QStringLiteral("+");
        case numbers::Op::subtract:
            return QString(QChar(0x2212));
        case numbers::Op::multiply:
            return QString(QChar(0x00D7));
        case numbers::Op::divide:
            return QString(QChar(0x00F7));
    }
    return QStringLiteral("?");
}

[[nodiscard]] QString step_text(const numbers::Step& step) {
    return QStringLiteral("%1 %2 %3 = %4")
        .arg(static_cast<qlonglong>(step.lhs))
        .arg(op_symbol(step.op))
        .arg(static_cast<qlonglong>(step.rhs))
        .arg(static_cast<qlonglong>(step.result));
}

[[nodiscard]] std::vector<int> ints_of(const QVariantList& list) {
    std::vector<int> values;
    values.reserve(static_cast<std::size_t>(list.size()));
    for (const QVariant& value : list) {
        values.push_back(value.toInt());
    }
    return values;
}

[[nodiscard]] std::vector<scoring::Claim> claims_of(const QVariantList& list) {
    std::vector<scoring::Claim> claims;
    for (const QVariant& entry : list) {
        const QVariantMap map = entry.toMap();
        scoring::Claim claim;
        const QVariant declared = map.value(QStringLiteral("declared"));
        if (declared.isValid() && !declared.isNull()) {
            claim.declared = declared.toLongLong();
        }
        const QString shown = map.value(QStringLiteral("shown")).toString();
        claim.shown = shown == QLatin1String("valid")     ? scoring::Shown::valid
                      : shown == QLatin1String("invalid") ? scoring::Shown::invalid
                                                          : scoring::Shown::not_yet;
        claims.push_back(claim);
    }
    return claims;
}

[[nodiscard]] QVariantMap group_map(const scoring::GroupResult& group) {
    QVariantList to_show;
    for (const std::size_t index : group.to_show) {
        to_show.push_back(static_cast<qulonglong>(index));
    }
    QVariantList points;
    for (const int value : group.points) {
        points.push_back(value);
    }
    QVariantMap map;
    map[QStringLiteral("toShow")] = to_show;
    map[QStringLiteral("points")] = points;
    map[QStringLiteral("settled")] = group.settled;
    return map;
}

[[nodiscard]] std::uint64_t fresh_seed() {
    return QRandomGenerator::system()->generate64();
}

[[nodiscard]] std::chrono::year_month_day to_chrono(QDate date) {
    return {std::chrono::year{date.year()}, std::chrono::month{static_cast<unsigned>(date.month())},
            std::chrono::day{static_cast<unsigned>(date.day())}};
}

}  // namespace

Game::Game(Solver& solver, bool debug_build, QObject* parent)
    : QObject(parent), solver_(solver), debug_build_(debug_build) {
    connect(&solver_, &Solver::dictionariesReadyChanged, this, &Game::readyChanged);
}

Game::~Game() = default;

bool Game::ready() const {
    return solver_.dictionariesReady();
}

int Game::submit(std::function<QVariantMap()> work) {
    const int id = next_id_++;
    run_async(this, std::move(work),
              [this, id](const QVariantMap& result) { emit finished(id, result); });
    return id;
}

std::shared_ptr<const ConundrumDeck> Game::DeckCache::deckFor(
    const std::shared_ptr<const letters::Dictionary>& wanted) {
    const std::scoped_lock lock(mutex);
    if (dictionary != wanted || !deck) {
        deck = std::make_shared<const ConundrumDeck>(*wanted);
        dictionary = wanted;
    }
    return deck;
}

std::shared_ptr<const letters::Dictionary> Game::dictionaryFor(const QString& language) const {
    if (language.isEmpty()) {
        return solver_.dictionaryHandle();
    }
    return solver_.bundledDictionaryHandle(language);
}

int Game::rackSize() const {
    return solver_.rackSize();
}

int Game::maxPoints(const QString& type) const {
    if (type == QLatin1String("letters")) {
        const auto rack = static_cast<std::size_t>(solver_.rackSize());
        return scoring::letters(rack, rack);
    }
    return 10;
}

// --- Dealing --------------------------------------------------------------------------------

int Game::dealLetters(const QString& difficulty) {
    const auto dictionary = solver_.dictionaryHandle();
    const Difficulty wanted = parse_difficulty(difficulty);
    const std::uint64_t seed = fresh_seed();
    return submit([dictionary, wanted, seed] {
        Random random{seed};
        const auto round = generate_letters(*dictionary, random, wanted);
        if (!round) {
            return failure(round.error());
        }
        return letters_map(round->rack, round->difficulty, dictionary->alphabet().rack_size);
    });
}

int Game::dealNumbers(int large_count, const QString& difficulty) {
    const Difficulty wanted = parse_difficulty(difficulty);
    const std::uint64_t seed = fresh_seed();
    return submit([large_count, wanted, seed] {
        Random random{seed};
        const auto round = generate_numbers(
            random, large_count < 0 ? std::nullopt : std::optional<int>{large_count}, wanted);
        return round ? numbers_map(*round) : failure(round.error());
    });
}

int Game::dealConundrum(const QString& difficulty) {
    const auto dictionary = solver_.dictionaryHandle();
    const Difficulty wanted = parse_difficulty(difficulty);
    const std::uint64_t seed = fresh_seed();
    return submit([decks = decks_, dictionary, wanted, seed] {
        Random random{seed};
        const auto round = decks->deckFor(dictionary)->deal(random, wanted);
        return round ? conundrum_map(*round) : failure(round.error());
    });
}

void Game::beginRack() {
    builder_ = std::make_unique<letters::RackBuilder>(solver_.dictionaryHandle()->alphabet());
    builder_random_ = std::make_unique<Random>(fresh_seed());
}

bool Game::pickLetter(const QString& kind) {
    if (!builder_) {
        beginRack();
    }
    const auto which = kind == QLatin1String("vowel") ? letters::LetterKind::vowel
                                                      : letters::LetterKind::consonant;
    return builder_->add(which, *builder_random_);
}

void Game::fillRack() {
    if (!builder_) {
        beginRack();
    }
    builder_->fill(*builder_random_);
}

QVariantMap Game::rackState() const {
    QVariantMap state;
    const auto& alphabet = solver_.dictionaryHandle()->alphabet();
    state[QStringLiteral("size")] = static_cast<int>(alphabet.rack_size);
    state[QStringLiteral("hasVowelRule")] = !alphabet.vowel_consonant_splits.empty();
    if (!builder_) {
        state[QStringLiteral("tiles")] = QStringList{};
        state[QStringLiteral("canVowel")] = false;
        state[QStringLiteral("canConsonant")] = false;
        state[QStringLiteral("complete")] = false;
        return state;
    }
    state[QStringLiteral("tiles")] = tiles_of(builder_->rack());
    state[QStringLiteral("canVowel")] = builder_->allows(letters::LetterKind::vowel);
    state[QStringLiteral("canConsonant")] = builder_->allows(letters::LetterKind::consonant);
    state[QStringLiteral("complete")] = builder_->complete();
    return state;
}

QVariantMap Game::rackRound() const {
    if (!builder_ || !builder_->complete()) {
        return {};
    }
    return letters_map(builder_->rack(), Difficulty::normal,
                       solver_.dictionaryHandle()->alphabet().rack_size);
}

// --- Checking and scoring --------------------------------------------------------------------

QVariantMap Game::checkWord(const QString& rack, const QString& word,
                            const QString& language) const {
    const auto dictionary = dictionaryFor(language);
    const auto checked =
        letters::check_word(*dictionary, rack.toLower().toStdString(), word.toLower().toStdString(),
                            scoring::kMinimumWordLength);
    QVariantMap result;
    result[QStringLiteral("valid")] = checked.has_value();
    result[QStringLiteral("length")] = checked ? static_cast<int>(*checked) : 0;
    result[QStringLiteral("points")] =
        checked ? scoring::letters(*checked, dictionary->alphabet().rack_size) : 0;
    result[QStringLiteral("fault")] = checked ? QString{} : fault_name(checked.error());
    return result;
}

int Game::tileForTyped(const QVariantList& tiles, const QVariantList& used, const QString& typed,
                       const QString& language) const {
    const auto dictionary = dictionaryFor(language);
    const auto& alphabet = dictionary->alphabet();
    const auto folded = [&alphabet](const QString& text) {
        std::vector<int> indices_out;
        for (const char32_t codepoint : letters::decode_utf8(text.toLower().toStdString())) {
            const auto folded_letters = alphabet.fold(codepoint);
            indices_out.insert(indices_out.end(), folded_letters.indices.begin(),
                               folded_letters.indices.begin() + folded_letters.count);
        }
        return indices_out;
    };
    const std::vector<int> wanted = folded(typed);
    if (wanted.empty()) {
        return -1;
    }
    for (qsizetype i = 0; i < tiles.size(); ++i) {
        if (used.contains(static_cast<int>(i))) {
            continue;
        }
        if (folded(tiles[i].toString()) == wanted) {
            return static_cast<int>(i);
        }
    }
    return -1;
}

QVariantMap Game::checkConundrum(const QString& scramble, const QString& word,
                                 const QString& language) const {
    const auto checked = conundrum::check_answer(
        *dictionaryFor(language), scramble.toLower().toStdString(), word.toLower().toStdString());
    QVariantMap result;
    result[QStringLiteral("correct")] = checked.has_value();
    result[QStringLiteral("fault")] = checked ? QString{} : fault_name(checked.error());
    return result;
}

QVariantMap Game::numbersStep(int lhs, const QString& op, int rhs) const {
    QVariantMap result;
    const auto parsed = parse_op(op);
    const auto applied =
        parsed ? numbers::apply(*parsed, lhs, rhs)
               : Result<numbers::Value>{std::unexpected(SolveError::non_positive_result)};
    result[QStringLiteral("ok")] = applied.has_value();
    result[QStringLiteral("result")] = applied ? static_cast<qlonglong>(*applied) : 0;
    QString fault;
    if (!applied) {
        fault = applied.error() == SolveError::division_not_exact ? QStringLiteral("notWhole")
                : applied.error() == SolveError::arithmetic_overflow
                    ? QStringLiteral("tooLarge")
                    : QStringLiteral("notPositive");
    }
    result[QStringLiteral("fault")] = fault;
    return result;
}

QVariantMap Game::scoreNumbers(const QVariantList& tiles, int target, const QVariantList& steps,
                               int answer) const {
    QVariantMap result;
    result[QStringLiteral("hasAnswer")] = answer > 0;
    result[QStringLiteral("valid")] = false;
    result[QStringLiteral("value")] = answer;
    result[QStringLiteral("distance")] = answer > 0 ? std::abs(answer - target) : target;
    result[QStringLiteral("points")] = 0;
    result[QStringLiteral("fault")] = QString{};
    result[QStringLiteral("step")] = 0;
    if (answer <= 0) {
        return result;
    }
    std::vector<numbers::Move> moves;
    for (const QVariant& entry : steps) {
        const QVariantList parts = entry.toList();
        const auto op = parts.size() == 3 ? parse_op(parts[1].toString()) : std::nullopt;
        if (!op) {
            result[QStringLiteral("fault")] = QStringLiteral("numberNotAvailable");
            result[QStringLiteral("step")] = static_cast<int>(moves.size());
            return result;
        }
        moves.push_back({parts[0].toInt(), *op, parts[2].toInt()});
    }
    const std::vector<int> tile_values = ints_of(tiles);
    const auto checked = numbers::check_answer(tile_values, moves, answer);
    if (!checked) {
        result[QStringLiteral("fault")] = fault_name(checked.error().fault);
        result[QStringLiteral("step")] = static_cast<int>(checked.error().step);
        return result;
    }
    result[QStringLiteral("valid")] = true;
    result[QStringLiteral("points")] = scoring::numbers(*checked, target);
    return result;
}

// --- Revealing -------------------------------------------------------------------------------

int Game::revealLetters(const QString& rack, const QString& language) {
    const auto dictionary = dictionaryFor(language);
    const std::string letters = rack.toLower().toStdString();
    return submit([dictionary, letters] {
        const auto matches = dictionary->find_matches(letters, scoring::kMinimumWordLength);
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("longest")] = QStringList{};
        result[QStringLiteral("maxLen")] = 0;
        result[QStringLiteral("groups")] = QVariantList{};
        if (!matches) {
            return result;
        }
        const auto length_of = [&dictionary](const std::string& word) {
            return static_cast<int>(
                letters::letter_count(letters::frequencies_of(word, dictionary->alphabet())));
        };
        // Longest first, alphabetical within a length.
        QVariantList groups;
        int group_len = -1;
        QStringList words;
        int count = 0;
        const auto flush = [&] {
            if (group_len >= 0) {
                QVariantMap group;
                group[QStringLiteral("len")] = group_len;
                group[QStringLiteral("count")] = count;
                group[QStringLiteral("words")] = words;
                groups.push_back(group);
            }
        };
        constexpr int kWordsKept = 60;
        for (const std::string& word : *matches) {
            const int length = length_of(word);
            if (length != group_len) {
                flush();
                group_len = length;
                words.clear();
                count = 0;
            }
            ++count;
            if (words.size() < kWordsKept) {
                words << from_utf8(word);
            }
        }
        flush();
        if (!groups.isEmpty()) {
            result[QStringLiteral("maxLen")] = groups.first().toMap().value("len");
            QStringList all_longest;
            for (const std::string& word : *matches) {
                if (length_of(word) != result[QStringLiteral("maxLen")].toInt()) {
                    break;
                }
                all_longest << from_utf8(word);
            }
            result[QStringLiteral("longest")] = all_longest;
        }
        result[QStringLiteral("groups")] = groups;
        return result;
    });
}

int Game::revealNumbers(const QVariantList& tiles, int target) {
    const std::vector<int> tile_values = ints_of(tiles);
    return submit([tile_values, target] {
        const auto best = numbers::best_solution(tile_values, target);
        if (!best) {
            return failure(best.error());
        }
        QStringList steps;
        for (const numbers::Step& step : best->steps()) {
            steps << step_text(step);
        }
        const auto value = best->value();
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("value")] = static_cast<qlonglong>(value);
        result[QStringLiteral("distance")] =
            static_cast<qlonglong>(value > target ? value - target : target - value);
        result[QStringLiteral("exact")] = value == target;
        result[QStringLiteral("steps")] = steps;
        return result;
    });
}

int Game::countSolutions(const QVariantList& tiles, int target) {
    const std::vector<int> tile_values = ints_of(tiles);
    return submit([tile_values, target] {
        const auto all = numbers::all_solutions(tile_values, target, 0);
        if (!all) {
            return failure(all.error());
        }
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("total")] = static_cast<qulonglong>(all->total);
        result[QStringLiteral("distance")] = static_cast<qlonglong>(all->distance);
        return result;
    });
}

int Game::revealConundrum(const QString& scramble, const QString& language) {
    const auto dictionary = dictionaryFor(language);
    const std::string letters = scramble.toLower().toStdString();
    return submit([dictionary, letters] {
        QStringList answers;
        const auto found = conundrum::ConundrumGame{*dictionary}.with_letters(letters).solve();
        if (found) {
            for (const std::string& word : *found) {
                answers << from_utf8(word);
            }
        }
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("answers")] = answers;
        return result;
    });
}

// --- Solve -----------------------------------------------------------------------------------

int Game::solveAllNumbers(const QVariantList& tiles, int target, int limit) {
    const std::vector<int> tile_values = ints_of(tiles);
    const std::size_t wanted = limit > 0 ? static_cast<std::size_t>(limit) : numbers::kAllSolutions;
    return submit([tile_values, target, wanted] {
        const auto all = numbers::all_solutions(tile_values, target, wanted);
        if (!all) {
            return failure(all.error());
        }
        QVariantList solutions;
        for (const numbers::Solution& solution : all->solutions) {
            QStringList steps;
            for (const numbers::Step& step : solution.steps()) {
                steps << step_text(step);
            }
            solutions.push_back(steps);
        }
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("solutions")] = solutions;
        result[QStringLiteral("total")] = static_cast<qulonglong>(all->total);
        result[QStringLiteral("distance")] = static_cast<qlonglong>(all->distance);
        result[QStringLiteral("exact")] = all->distance == 0;
        return result;
    });
}

int Game::rateLetters(const QString& rack) {
    const auto dictionary = solver_.dictionaryHandle();
    const std::string letters = rack.toLower().toStdString();
    return submit([dictionary, letters] {
        const LettersRating rating = rate_letters(*dictionary, letters);
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("difficulty")] = difficulty_name(rating.difficulty);
        result[QStringLiteral("longest")] = static_cast<qulonglong>(rating.longest);
        result[QStringLiteral("words")] = static_cast<qulonglong>(rating.words);
        return result;
    });
}

int Game::rateNumbers(const QVariantList& tiles, int target) {
    const std::vector<int> tile_values = ints_of(tiles);
    return submit([tile_values, target] {
        const auto rating = countdown::rate_numbers(tile_values, target);
        if (!rating) {
            return failure(rating.error());
        }
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("exact")] = rating->has_value();
        result[QStringLiteral("fewestSteps")] = rating->has_value() ? (*rating)->fewest_steps : 0;
        result[QStringLiteral("difficulty")] =
            rating->has_value() ? difficulty_name((*rating)->difficulty) : QString();
        return result;
    });
}

int Game::rateConundrum(const QString& scramble) {
    const auto dictionary = solver_.dictionaryHandle();
    const std::string letters = scramble.toLower().toStdString();
    return submit([dictionary, letters] {
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("difficulty")] = QString();
        const auto found = conundrum::ConundrumGame{*dictionary}.with_letters(letters).solve();
        if (found && !found->empty()) {
            result[QStringLiteral("difficulty")] =
                difficulty_name(rate_conundrum(dictionary->alphabet(), found->front(), letters));
        }
        return result;
    });
}

// --- Host ------------------------------------------------------------------------------------

QVariantMap Game::scoreHostLetters(const QVariantList& claims) const {
    return group_map(
        scoring::letters_group(claims_of(claims), static_cast<std::size_t>(solver_.rackSize())));
}

QVariantMap Game::scoreHostNumbers(const QVariantList& claims, int target) const {
    return group_map(scoring::numbers_group(claims_of(claims), target));
}

// --- Daily -----------------------------------------------------------------------------------

QString Game::today() const {
    if (debug_build_) {
        const QByteArray override = qgetenv("COUNTDOWN_TODAY");
        if (!override.isEmpty() && parse_iso_date(QString::fromLatin1(override))) {
            return QString::fromLatin1(override);
        }
    }
    return format_iso_date(to_chrono(QDate::currentDate()));
}

int Game::dailyNumber(const QString& date) const {
    const auto parsed = parse_iso_date(date);
    if (!parsed) {
        return 0;
    }
    const auto number = daily::set_number(*parsed);
    return number ? *number : 0;
}

QString Game::dailyFirstDate() const {
    return format_iso_date(daily::kFirstDate);
}

QString Game::dailyLanguage() const {
    return daily::large_enough(*solver_.bundledDictionaryHandle()) ? solver_.wordListLanguage()
                                                                   : QStringLiteral("en");
}

bool Game::solvesLanguage(const QString& language) const {
    return language.isEmpty() || language == solver_.wordListLanguage();
}

int Game::makeDailySet(const QString& date) {
    const auto parsed = parse_iso_date(date);
    // Never the player's own word list, and the English list where the language's is too small.
    const QString language_code = dailyLanguage();
    const auto dictionary = dictionaryFor(language_code);
    const std::string language = language_code.toStdString();
    return submit([parsed, dictionary, language] {
        if (!parsed) {
            return failure(SolveError::date_out_of_range);
        }
        const auto set = daily::make_set(*parsed, language, *dictionary);
        if (!set) {
            return failure(set.error());
        }
        const std::size_t rack_size = dictionary->alphabet().rack_size;
        QVariantList rounds;
        // The list a round was made from is the list it is checked against, whatever the display
        // language is by then.
        const auto add_word_round = [&rounds, &set](QVariantMap round) {
            round[QStringLiteral("language")] = QString::fromStdString(set->language);
            rounds.push_back(round);
        };
        add_word_round(
            letters_map(set->first_letters.rack, set->first_letters.difficulty, rack_size));
        rounds.push_back(numbers_map(set->first_numbers));
        add_word_round(
            letters_map(set->second_letters.rack, set->second_letters.difficulty, rack_size));
        rounds.push_back(numbers_map(set->second_numbers));
        add_word_round(conundrum_map(set->conundrum));
        QVariantMap result;
        result[QStringLiteral("ok")] = true;
        result[QStringLiteral("number")] = set->number;
        result[QStringLiteral("date")] = format_iso_date(set->date);
        result[QStringLiteral("language")] = QString::fromStdString(set->language);
        result[QStringLiteral("version")] = set->generator_version;
        result[QStringLiteral("rounds")] = rounds;
        return result;
    });
}

}  // namespace countdown::app
