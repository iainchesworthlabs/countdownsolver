// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/difficulty.hpp>

#include <countdown/numbers/search.hpp>

#include <algorithm>
#include <string>
#include <vector>

namespace countdown {
namespace {

// The length of the longest stretch that appears in both.
[[nodiscard]] std::size_t longest_shared_run(std::string_view a, std::string_view b) {
    std::size_t longest = 0;
    // run[j]: how long the shared stretch ending at the current letter of `a`
    // and letter j - 1 of `b` is.
    std::vector<std::size_t> run(b.size() + 1, 0);
    for (const char letter : a) {
        for (std::size_t j = b.size(); j > 0; --j) {
            run[j] = b[j - 1] == letter ? run[j - 1] + 1 : 0;
            longest = std::max(longest, run[j]);
        }
    }
    return longest;
}

}  // namespace

LettersRating rate_letters(const letters::Dictionary& dictionary, std::string_view rack) {
    const std::vector<std::size_t> counts = dictionary.match_counts(rack);
    LettersRating rating;
    for (std::size_t length = counts.size(); length-- > 1;) {
        if (counts[length] > 0) {
            rating.longest = length;
            rating.words = counts[length] + counts[length - 1];
            break;
        }
    }
    rating.difficulty = letters_difficulty(rating.longest, rating.words);
    return rating;
}

Result<std::optional<NumbersRating>> rate_numbers(std::span<const int> tiles, int target,
                                                  const std::stop_token& stop) {
    return numbers::best_solution(tiles, target, stop)
        .transform([target](const numbers::Solution& best) -> std::optional<NumbersRating> {
            if (best.value() != target) {
                return std::nullopt;
            }
            const int steps = static_cast<int>(best.steps().size());
            return NumbersRating{steps, numbers_difficulty(steps)};
        });
}

Difficulty rate_conundrum(const letters::Alphabet& alphabet, std::string_view answer,
                          std::string_view scramble) {
    const std::string answer_slots = letters::letter_slots(answer, alphabet).value_or("");
    const std::string scramble_slots = letters::letter_slots(scramble, alphabet).value_or("");
    return conundrum_difficulty(longest_shared_run(answer_slots, scramble_slots));
}

}  // namespace countdown
