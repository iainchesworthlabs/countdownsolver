// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <chrono>
#include <cstddef>
#include <cstdint>
#include <span>

// Streaks and totals worked out from a saved history. The caller supplies the
// history and today's date; nothing here reads a clock or a file.
namespace countdown::statistics {

// The number of consecutive completed dates ending today, or ending yesterday if
// today is not completed yet; otherwise 0. The dates may be in any order and
// repeat. Invalid dates and dates after today are ignored; an invalid today
// gives 0.
[[nodiscard]] int current_streak(std::span<const std::chrono::year_month_day> completed,
                                 std::chrono::year_month_day today);

// The longest run of consecutive completed dates anywhere in the history.
[[nodiscard]] int best_streak(std::span<const std::chrono::year_month_day> completed);

enum class RoundType : std::uint8_t {
    letters,
    numbers,
    conundrum,
};

struct RoundResult {
    RoundType type;
    int points = 0;
    int maximum_points = 0;
    std::size_t word_length = 0;  // of a valid word in a letters round, else 0
    bool exact = false;           // a numbers round answered exactly

    bool operator==(const RoundResult&) const = default;
};

struct RoundTotals {
    int played = 0;
    int points = 0;
    int full_points = 0;  // rounds that scored everything there was to score

    bool operator==(const RoundTotals&) const = default;
};

struct Totals {
    RoundTotals letters;
    RoundTotals numbers;
    RoundTotals conundrum;
    std::size_t longest_word = 0;
    int exact_numbers = 0;

    bool operator==(const Totals&) const = default;
};

[[nodiscard]] Totals totals(std::span<const RoundResult> results) noexcept;

}  // namespace countdown::statistics
