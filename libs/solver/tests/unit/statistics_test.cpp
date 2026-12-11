// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/statistics.hpp>

#include <catch2/catch_test_macros.hpp>

#include <chrono>
#include <vector>

using namespace countdown::statistics;

namespace {

using Dates = std::vector<std::chrono::year_month_day>;

constexpr std::chrono::year_month_day date(int year, unsigned month, unsigned day) {
    return std::chrono::year{year} / std::chrono::month{month} / std::chrono::day{day};
}

constexpr auto kToday = date(2026, 6, 15);

}  // namespace

TEST_CASE("an empty history has no streak", "[statistics][streak]") {
    CHECK(current_streak({}, kToday) == 0);
    CHECK(best_streak({}) == 0);
}

TEST_CASE("a streak ending today counts today", "[statistics][streak]") {
    const Dates completed{date(2026, 6, 13), date(2026, 6, 14), date(2026, 6, 15)};

    CHECK(current_streak(completed, kToday) == 3);
    CHECK(best_streak(completed) == 3);
}

TEST_CASE("a streak survives while today is still to be done", "[statistics][streak]") {
    const Dates completed{date(2026, 6, 13), date(2026, 6, 14)};

    CHECK(current_streak(completed, kToday) == 2);
}

TEST_CASE("a streak that ended before yesterday is over", "[statistics][streak]") {
    const Dates completed{date(2026, 6, 12), date(2026, 6, 13)};

    CHECK(current_streak(completed, kToday) == 0);
    CHECK(best_streak(completed) == 2);
}

TEST_CASE("a one-day gap breaks a streak", "[statistics][streak]") {
    const Dates completed{date(2026, 6, 10), date(2026, 6, 11), date(2026, 6, 12),
                          date(2026, 6, 14), date(2026, 6, 15)};

    CHECK(current_streak(completed, kToday) == 2);
    CHECK(best_streak(completed) == 3);
}

TEST_CASE("order and repeats do not matter", "[statistics][streak]") {
    const Dates completed{date(2026, 6, 15), date(2026, 6, 13), date(2026, 6, 14),
                          date(2026, 6, 15), date(2026, 6, 13)};

    CHECK(current_streak(completed, kToday) == 3);
    CHECK(best_streak(completed) == 3);
}

TEST_CASE("a streak runs across a year end", "[statistics][streak]") {
    const Dates completed{date(2026, 12, 30), date(2026, 12, 31), date(2027, 1, 1),
                          date(2027, 1, 2)};

    CHECK(current_streak(completed, date(2027, 1, 2)) == 4);
    CHECK(best_streak(completed) == 4);
}

TEST_CASE("a streak runs across 29 February", "[statistics][streak]") {
    const Dates completed{date(2028, 2, 28), date(2028, 2, 29), date(2028, 3, 1)};

    CHECK(current_streak(completed, date(2028, 3, 1)) == 3);
    CHECK(best_streak(completed) == 3);

    const Dates skipped{date(2028, 2, 28), date(2028, 3, 1)};
    CHECK(best_streak(skipped) == 1);
}

TEST_CASE("dates after today do not count towards the current streak", "[statistics][streak]") {
    // The device's date has been moved back.
    const Dates completed{date(2026, 6, 14), date(2026, 6, 15), date(2026, 6, 16),
                          date(2026, 6, 17), date(2026, 6, 18)};

    CHECK(current_streak(completed, kToday) == 2);
    CHECK(best_streak(completed) == 5);

    const Dates only_future{date(2026, 6, 16)};
    CHECK(current_streak(only_future, kToday) == 0);
}

TEST_CASE("invalid dates are ignored", "[statistics][streak]") {
    const Dates completed{date(2026, 2, 28), date(2026, 2, 29), date(2026, 3, 1),
                          date(2026, 13, 1)};

    CHECK(best_streak(completed) == 2);
    CHECK(current_streak(completed, date(2026, 3, 1)) == 2);
    CHECK(current_streak(completed, date(2026, 2, 29)) == 0);
}

TEST_CASE("no results give empty totals", "[statistics][totals]") {
    CHECK(totals({}) == Totals{});
}

TEST_CASE("totals are kept per round type", "[statistics][totals]") {
    const std::vector<RoundResult> results{
        {.type = RoundType::letters, .points = 18, .maximum_points = 18, .word_length = 9},
        {.type = RoundType::letters, .points = 6, .maximum_points = 8, .word_length = 6},
        {.type = RoundType::numbers, .points = 10, .maximum_points = 10, .exact = true},
        {.type = RoundType::numbers, .points = 7, .maximum_points = 10},
        {.type = RoundType::numbers, .points = 0, .maximum_points = 10},
        {.type = RoundType::conundrum, .points = 10, .maximum_points = 10},
    };

    const Totals expected{.letters = {.played = 2, .points = 24, .full_points = 1},
                          .numbers = {.played = 3, .points = 17, .full_points = 1},
                          .conundrum = {.played = 1, .points = 10, .full_points = 1},
                          .longest_word = 9,
                          .exact_numbers = 1};
    CHECK(totals(results) == expected);
}

TEST_CASE("a round with nothing to win is not a full-points round", "[statistics][totals]") {
    const std::vector<RoundResult> results{{.type = RoundType::letters}};

    CHECK(totals(results).letters == RoundTotals{.played = 1});
}

TEST_CASE("word length and exactness count only for their own round type", "[statistics][totals]") {
    const std::vector<RoundResult> results{
        {.type = RoundType::conundrum, .word_length = 9, .exact = true},
        {.type = RoundType::numbers, .word_length = 8},
        {.type = RoundType::letters, .word_length = 5, .exact = true},
    };
    const auto summed = totals(results);

    CHECK(summed.longest_word == 5);
    CHECK(summed.exact_numbers == 0);
}
