// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/rounds.hpp>

#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/draw.hpp>
#include <countdown/numbers/search.hpp>

#include <algorithm>
#include <array>
#include <cstddef>
#include <functional>
#include <ranges>
#include <utility>

// The order in which these functions draw from `random` is part of the Daily
// generator: changing it changes the sets.

namespace countdown {
namespace {

constexpr std::size_t kTiles = 6;
constexpr int kMaxLarge = 4;
constexpr int kMinimumGeneratedSteps = 2;
constexpr int kScrambleAttempts = 100;
// Far more draws of tiles than any difficulty needs; it only bounds the loop.
constexpr int kTileAttempts = 1000;

[[nodiscard]] std::vector<int> draw_tiles(Random& random, int large_count) {
    std::array<int, 4> large{25, 50, 75, 100};
    std::array<int, 20> small{1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10};
    random.shuffle(large);
    random.shuffle(small);

    std::vector<int> tiles(large.begin(), large.begin() + large_count);
    tiles.insert(tiles.end(), small.begin(),
                 small.begin() + (static_cast<int>(kTiles) - large_count));
    return tiles;
}

// The targets the tiles reach at a difficulty, ascending.
[[nodiscard]] std::vector<int> targets_at(const numbers::FewestSteps& fewest,
                                          Difficulty difficulty) {
    std::vector<int> targets;
    for (std::size_t i = 0; i < fewest.size(); ++i) {
        const std::optional<int> steps = fewest[i];
        if (steps && *steps >= kMinimumGeneratedSteps && numbers_difficulty(*steps) == difficulty) {
            targets.push_back(numbers::kLowestGeneratedTarget + static_cast<int>(i));
        }
    }
    return targets;
}

[[nodiscard]] NumbersRound pick_target(Random& random, std::vector<int> tiles,
                                       const numbers::FewestSteps& fewest,
                                       const std::vector<int>& targets, Difficulty difficulty) {
    const int target = targets[static_cast<std::size_t>(random.below(targets.size()))];
    const auto index = static_cast<std::size_t>(target - numbers::kLowestGeneratedTarget);
    return NumbersRound{std::move(tiles), target, fewest[index].value_or(0), difficulty};
}

// The difficulties to try, nearest to the one wanted first and the easier of two
// equally near.
[[nodiscard]] std::array<Difficulty, 3> nearest_first(Difficulty wanted) noexcept {
    switch (wanted) {
        case Difficulty::easy:
            return {Difficulty::easy, Difficulty::normal, Difficulty::hard};
        case Difficulty::hard:
            return {Difficulty::hard, Difficulty::normal, Difficulty::easy};
        case Difficulty::normal:
            break;
    }
    return {Difficulty::normal, Difficulty::easy, Difficulty::hard};
}

}  // namespace

Result<LettersRound> generate_letters(const letters::Dictionary& dictionary, Random& random,
                                      Difficulty difficulty, const std::stop_token& stop) {
    for (int attempt = 1;; ++attempt) {
        if (stop.stop_requested()) {
            return std::unexpected(SolveError::cancelled);
        }
        std::string rack = letters::draw_rack(dictionary.alphabet(), random);
        const LettersRating rating = rate_letters(dictionary, rack);
        const bool wanted =
            rating.longest >= kShortestAcceptableWord && rating.difficulty == difficulty;
        if (wanted || attempt >= kLettersAttempts) {
            return LettersRound{std::move(rack), rating.difficulty};
        }
    }
}

Result<NumbersRound> generate_numbers(Random& random, std::optional<int> large_count,
                                      Difficulty difficulty, const std::stop_token& stop) {
    if (large_count && (*large_count < 0 || *large_count > kMaxLarge)) {
        return std::unexpected(SolveError::count_out_of_range);
    }
    const int large = large_count ? *large_count : static_cast<int>(random.below(kMaxLarge + 1));

    for (int attempt = 0; attempt < kTileAttempts; ++attempt) {
        std::vector<int> tiles = draw_tiles(random, large);
        const auto fewest = numbers::fewest_steps(tiles, stop);
        if (!fewest) {
            return std::unexpected(fewest.error());
        }
        const std::vector<int> targets = targets_at(*fewest, difficulty);
        if (!targets.empty()) {
            return pick_target(random, std::move(tiles), *fewest, targets, difficulty);
        }
    }
    return std::unexpected(SolveError::no_solution);
}

Result<NumbersRound> generate_target(Random& random, std::span<const int> tiles,
                                     Difficulty difficulty, const std::stop_token& stop) {
    const auto fewest = numbers::fewest_steps(tiles, stop);
    if (!fewest) {
        return std::unexpected(fewest.error());
    }
    for (const Difficulty candidate : nearest_first(difficulty)) {
        const std::vector<int> targets = targets_at(*fewest, candidate);
        if (!targets.empty()) {
            return pick_target(random, {tiles.begin(), tiles.end()}, *fewest, targets, candidate);
        }
    }
    return std::unexpected(SolveError::no_solution);
}

ConundrumDeck::ConundrumDeck(const letters::Dictionary& dictionary)
    : alphabet_(dictionary.alphabet()) {
    std::vector<Word> words;
    for (std::string& spelling : dictionary.words_of_length(alphabet_.rack_size)) {
        std::string slots = letters::letter_slots(spelling, alphabet_).value_or("");
        words.push_back(Word{std::move(spelling), std::move(slots)});
    }

    // Words with the same letters in sorted order are anagrams of each other.
    const auto sorted_letters = [](const Word& word) {
        std::string key = word.slots;
        std::ranges::sort(key);
        return key;
    };
    std::vector<std::string> keys =
        words | std::views::transform(sorted_letters) | std::ranges::to<std::vector<std::string>>();
    std::ranges::sort(keys);

    for (Word& word : words) {
        const bool only_word = std::ranges::equal_range(keys, sorted_letters(word)).size() == 1;
        // A word of one repeated letter reads the same however it is shuffled.
        const bool can_scramble =
            std::ranges::adjacent_find(word.slots, std::ranges::not_equal_to{}) != word.slots.end();
        if (only_word && can_scramble) {
            words_.push_back(std::move(word));
        }
    }
}

Result<ConundrumRound> ConundrumDeck::deal(Random& random, Difficulty difficulty,
                                           const std::stop_token& stop) const {
    if (words_.empty()) {
        return std::unexpected(SolveError::no_solution);
    }
    const Word& word = words_[static_cast<std::size_t>(random.below(words_.size()))];

    std::string slots = word.slots;
    for (int shuffles = 1;; ++shuffles) {
        if (stop.stop_requested()) {
            return std::unexpected(SolveError::cancelled);
        }
        random.shuffle(slots);
        if (slots == word.slots) {
            continue;
        }
        std::string scramble;
        for (const char slot : slots) {
            scramble += alphabet_.display_letters[static_cast<std::size_t>(slot)];
        }
        const Difficulty actual = rate_conundrum(alphabet_, word.spelling, scramble);
        if (actual == difficulty || shuffles > kScrambleAttempts) {
            return ConundrumRound{std::move(scramble), word.spelling, actual};
        }
    }
}

Result<ConundrumRound> generate_conundrum(const letters::Dictionary& dictionary, Random& random,
                                          Difficulty difficulty, const std::stop_token& stop) {
    if (stop.stop_requested()) {
        return std::unexpected(SolveError::cancelled);
    }
    return ConundrumDeck(dictionary).deal(random, difficulty, stop);
}

}  // namespace countdown
