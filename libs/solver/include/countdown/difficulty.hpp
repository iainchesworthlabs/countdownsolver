// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/error.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/dictionary.hpp>

#include <cstddef>
#include <optional>
#include <span>
#include <stop_token>
#include <string_view>

// How hard a round is. The generators and Solve use the same ratings.

namespace countdown {

enum class Difficulty {
    easy,
    normal,
    hard,
};

// Every threshold, in one place. Once Daily has shipped, changing one changes
// the sets, so it needs a new generator version.
namespace thresholds {

// Letters: L is the longest word's length and n the number of words of length
// L - 1 or more. Hard is tested first.
inline constexpr std::size_t kHardLettersLongest = 5;  // hard when L is this or less,
inline constexpr std::size_t kHardLettersWords = 3;    // or n is this or less
inline constexpr std::size_t kEasyLettersLongest = 7;  // easy when L is this or more
inline constexpr std::size_t kEasyLettersWords = 10;   // and n is this or more

// Numbers: the fewest steps to the exact target.
inline constexpr int kEasyNumbersSteps = 3;    // easy up to this
inline constexpr int kNormalNumbersSteps = 4;  // normal at this, hard above

// Conundrum: the longest run of the answer's letters left unbroken in the
// scramble.
inline constexpr std::size_t kEasyConundrumRun = 3;    // easy from this
inline constexpr std::size_t kNormalConundrumRun = 2;  // normal at this, hard below

}  // namespace thresholds

[[nodiscard]] constexpr Difficulty letters_difficulty(std::size_t longest,
                                                      std::size_t words) noexcept {
    if (longest <= thresholds::kHardLettersLongest || words <= thresholds::kHardLettersWords) {
        return Difficulty::hard;
    }
    if (longest >= thresholds::kEasyLettersLongest && words >= thresholds::kEasyLettersWords) {
        return Difficulty::easy;
    }
    return Difficulty::normal;
}

[[nodiscard]] constexpr Difficulty numbers_difficulty(int fewest_steps) noexcept {
    if (fewest_steps <= thresholds::kEasyNumbersSteps) {
        return Difficulty::easy;
    }
    return fewest_steps <= thresholds::kNormalNumbersSteps ? Difficulty::normal : Difficulty::hard;
}

[[nodiscard]] constexpr Difficulty conundrum_difficulty(std::size_t longest_run) noexcept {
    if (longest_run >= thresholds::kEasyConundrumRun) {
        return Difficulty::easy;
    }
    return longest_run >= thresholds::kNormalConundrumRun ? Difficulty::normal : Difficulty::hard;
}

struct LettersRating {
    std::size_t longest = 0;  // the longest word's length; 0 when there is no word
    std::size_t words = 0;    // how many words are that long or one letter shorter
    Difficulty difficulty = Difficulty::hard;
};

[[nodiscard]] LettersRating rate_letters(const letters::Dictionary& dictionary,
                                         std::string_view rack);

struct NumbersRating {
    int fewest_steps = 0;
    Difficulty difficulty = Difficulty::easy;
};

// nullopt when the tiles cannot make the target exactly. Takes the same tiles
// and targets as numbers::best_solution, and reports the same errors.
[[nodiscard]] Result<std::optional<NumbersRating>> rate_numbers(std::span<const int> tiles,
                                                                int target,
                                                                const std::stop_token& stop = {});

// Both are compared as folded letters.
[[nodiscard]] Difficulty rate_conundrum(const letters::Alphabet& alphabet, std::string_view answer,
                                        std::string_view scramble);

}  // namespace countdown
