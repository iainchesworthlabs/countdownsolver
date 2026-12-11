// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/numbers/check.hpp>
#include <countdown/numbers/numbers_game.hpp>

#include <catch2/catch_test_macros.hpp>

#include <array>
#include <limits>
#include <vector>

using namespace countdown::numbers;

namespace {

constexpr std::array<int, 6> kTiles{75, 25, 3, 6, 2, 3};

void check_failure(const std::vector<Move>& moves, Value declared, std::size_t step,
                   AnswerFault fault) {
    const auto result = check_answer(kTiles, moves, declared);
    REQUIRE_FALSE(result.has_value());
    CHECK(result.error() == AnswerFailure{step, fault});
}

}  // namespace

TEST_CASE("sound working that leaves the declared number is valid", "[check][numbers]") {
    const std::vector<Move> moves{{75, Op::multiply, 6}, {25, Op::add, 3}, {450, Op::subtract, 28}};
    const auto result = check_answer(kTiles, moves, 422);
    REQUIRE(result.has_value());
    CHECK(*result == 422);
}

TEST_CASE("the declared number need not be the last result", "[check][numbers]") {
    const std::vector<Move> moves{{75, Op::multiply, 6}, {25, Op::add, 2}};
    CHECK(check_answer(kTiles, moves, 450).has_value());
    CHECK(check_answer(kTiles, moves, 27).has_value());
    // An unused tile is still available too.
    CHECK(check_answer(kTiles, moves, 3).has_value());
}

TEST_CASE("a declared tile with no steps is valid", "[check][numbers]") {
    CHECK(check_answer(kTiles, {}, 75).has_value());
    check_failure({}, 100, 0, AnswerFault::declared_not_available);
}

TEST_CASE("reusing a tile is refused", "[check][numbers]") {
    check_failure({{75, Op::add, 75}}, 150, 0, AnswerFault::number_not_available);
    check_failure({{75, Op::add, 6}, {75, Op::add, 2}}, 77, 1, AnswerFault::number_not_available);
}

TEST_CASE("a tile that appears twice can be used twice", "[check][numbers]") {
    CHECK(check_answer(kTiles, std::vector<Move>{{3, Op::multiply, 3}}, 9).has_value());
}

TEST_CASE("reusing a result is refused", "[check][numbers]") {
    check_failure({{75, Op::add, 25}, {100, Op::add, 6}, {100, Op::add, 2}}, 102, 2,
                  AnswerFault::number_not_available);
}

TEST_CASE("using a number that has not been made is refused", "[check][numbers]") {
    check_failure({{450, Op::add, 2}, {75, Op::multiply, 6}}, 452, 0,
                  AnswerFault::number_not_available);
}

TEST_CASE("a zero or negative result is refused", "[check][numbers]") {
    check_failure({{3, Op::subtract, 3}}, 75, 0, AnswerFault::result_not_positive);
    check_failure({{25, Op::subtract, 75}}, 50, 0, AnswerFault::result_not_positive);
}

TEST_CASE("an inexact division is refused", "[check][numbers]") {
    check_failure({{75, Op::add, 6}, {25, Op::divide, 2}}, 81, 1, AnswerFault::division_not_exact);
    check_failure({{2, Op::divide, 6}}, 75, 0, AnswerFault::division_not_exact);
}

TEST_CASE("an overflowing result is refused", "[check][numbers]") {
    constexpr int big = std::numeric_limits<int>::max();
    const std::array<int, 4> tiles{big, big, big, big};
    const std::vector<Move> moves{{big, Op::multiply, big}, {Value{big} * big, Op::multiply, big}};
    const auto result = check_answer(tiles, moves, 1);
    REQUIRE_FALSE(result.has_value());
    CHECK(result.error() == AnswerFailure{1, AnswerFault::result_too_large});
}

TEST_CASE("tiles that are not positive are never available", "[check][numbers]") {
    const std::array<int, 3> tiles{0, -5, 7};
    CHECK(check_answer(tiles, {}, 7).has_value());
    CHECK_FALSE(check_answer(tiles, {}, 0).has_value());
    CHECK_FALSE(check_answer(tiles, std::vector<Move>{{7, Op::subtract, -5}}, 12).has_value());
}

TEST_CASE("the solver's own solution passes the check", "[check][numbers]") {
    const std::array<int, 6> tiles{75, 50, 2, 3, 8, 7};
    const auto outcome = NumbersGame{}.with_target(812).with_numbers(tiles).solve();
    REQUIRE(outcome.has_value());
    const auto moves = moves_of(outcome->solution);
    CHECK(moves.size() == outcome->solution.steps().size());
    CHECK(check_answer(tiles, moves, outcome->solution.value()).has_value());
}
