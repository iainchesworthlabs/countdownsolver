// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/scoring.hpp>

#include <catch2/catch_test_macros.hpp>

#include <cstddef>
#include <cstdint>
#include <limits>
#include <optional>
#include <vector>

// No using-directive: scoring::numbers would collide with the countdown::numbers namespace.
namespace scoring = countdown::scoring;
using scoring::Claim;
using scoring::Shown;

namespace {

using Indices = std::vector<std::size_t>;
using Points = std::vector<int>;

}  // namespace

TEST_CASE("a word scores its length, doubled when it fills the rack", "[scoring][letters]") {
    STATIC_REQUIRE(scoring::letters(9, 9) == 18);
    STATIC_REQUIRE(scoring::letters(8, 9) == 8);
    STATIC_REQUIRE(scoring::letters(10, 10) == 20);
    STATIC_REQUIRE(scoring::letters(9, 10) == 9);
    STATIC_REQUIRE(scoring::letters(3, 9) == 3);
}

TEST_CASE("a word too short or too long for the rack scores nothing", "[scoring][letters]") {
    STATIC_REQUIRE(scoring::letters(0, 9) == 0);
    STATIC_REQUIRE(scoring::letters(2, 9) == 0);
    STATIC_REQUIRE(scoring::letters(10, 9) == 0);
    STATIC_REQUIRE(scoring::letters(2, 2) == 0);
}

TEST_CASE("a number scores by its distance from the target", "[scoring][numbers]") {
    STATIC_REQUIRE(scoring::numbers(500, 500) == 10);

    STATIC_REQUIRE(scoring::numbers(501, 500) == 7);
    STATIC_REQUIRE(scoring::numbers(499, 500) == 7);
    STATIC_REQUIRE(scoring::numbers(505, 500) == 7);
    STATIC_REQUIRE(scoring::numbers(495, 500) == 7);

    STATIC_REQUIRE(scoring::numbers(506, 500) == 5);
    STATIC_REQUIRE(scoring::numbers(494, 500) == 5);
    STATIC_REQUIRE(scoring::numbers(510, 500) == 5);
    STATIC_REQUIRE(scoring::numbers(490, 500) == 5);

    STATIC_REQUIRE(scoring::numbers(511, 500) == 0);
    STATIC_REQUIRE(scoring::numbers(489, 500) == 0);
}

TEST_CASE("no number scores nothing", "[scoring][numbers]") {
    STATIC_REQUIRE(scoring::numbers(std::nullopt, 500) == 0);
}

TEST_CASE("extreme numbers do not overflow", "[scoring][numbers]") {
    constexpr auto lowest = std::numeric_limits<std::int64_t>::min();
    constexpr auto highest = std::numeric_limits<std::int64_t>::max();

    STATIC_REQUIRE(scoring::numbers(lowest, highest) == 0);
    STATIC_REQUIRE(scoring::numbers(highest, lowest) == 0);
    STATIC_REQUIRE(scoring::numbers(lowest, 500) == 0);
    STATIC_REQUIRE(scoring::numbers(highest, highest) == 10);
    STATIC_REQUIRE(scoring::numbers(lowest, lowest + 6) == 5);
}

TEST_CASE("a conundrum scores ten or nothing", "[scoring][conundrum]") {
    STATIC_REQUIRE(scoring::conundrum(true) == 10);
    STATIC_REQUIRE(scoring::conundrum(false) == 0);
}

TEST_CASE("the best claim is asked to show first", "[scoring][group]") {
    const std::vector<Claim> claims{{6}, {8}, {std::nullopt}, {8}};
    const auto result = scoring::letters_group(claims, 9);

    CHECK_FALSE(result.settled);
    CHECK(result.to_show == Indices{1, 3});
    CHECK(result.points == Points{0, 0, 0, 0});
}

TEST_CASE("only those still to show are asked", "[scoring][group]") {
    // One valid answer is not enough to settle while an equal claim is unchecked.
    const std::vector<Claim> claims{{8, Shown::valid}, {8}, {7}};
    const auto result = scoring::letters_group(claims, 9);

    CHECK_FALSE(result.settled);
    CHECK(result.to_show == Indices{1});
    CHECK(result.points == Points{0, 0, 0});
}

TEST_CASE("a tie at the best claim scores for all who are valid", "[scoring][group]") {
    const std::vector<Claim> claims{{7, Shown::valid}, {6}, {7, Shown::valid}, {7, Shown::invalid}};
    const auto result = scoring::letters_group(claims, 9);

    CHECK(result.settled);
    CHECK(result.to_show.empty());
    CHECK(result.points == Points{7, 0, 7, 0});
}

TEST_CASE("a word filling the rack scores double in a group", "[scoring][group]") {
    const std::vector<Claim> claims{{9, Shown::valid}, {8}};

    CHECK(scoring::letters_group(claims, 9).points == Points{18, 0});
}

TEST_CASE("when the best claim fails the next is checked", "[scoring][group]") {
    std::vector<Claim> claims{{8, Shown::invalid}, {7}, {6}};

    const auto asking = scoring::letters_group(claims, 9);
    CHECK_FALSE(asking.settled);
    CHECK(asking.to_show == Indices{1});
    CHECK(asking.points == Points{0, 0, 0});

    claims[1].shown = Shown::valid;
    const auto settled = scoring::letters_group(claims, 9);
    CHECK(settled.settled);
    CHECK(settled.to_show.empty());
    CHECK(settled.points == Points{0, 7, 0});
}

TEST_CASE("answers shown below the best level are ignored", "[scoring][group]") {
    const std::vector<Claim> claims{{8}, {7, Shown::valid}};
    const auto result = scoring::letters_group(claims, 9);

    CHECK_FALSE(result.settled);
    CHECK(result.to_show == Indices{0});
    CHECK(result.points == Points{0, 0});
}

TEST_CASE("one above and one below the target are the same claim", "[scoring][group]") {
    std::vector<Claim> claims{{503}, {497}, {504}};

    const auto asking = scoring::numbers_group(claims, 500);
    CHECK_FALSE(asking.settled);
    CHECK(asking.to_show == Indices{0, 1});

    claims[0].shown = Shown::invalid;
    claims[1].shown = Shown::valid;
    const auto one_valid = scoring::numbers_group(claims, 500);
    CHECK(one_valid.settled);
    CHECK(one_valid.points == Points{0, 7, 0});

    claims[0].shown = Shown::valid;
    CHECK(scoring::numbers_group(claims, 500).points == Points{7, 7, 0});
}

TEST_CASE("the nearest number is checked first", "[scoring][group]") {
    const std::vector<Claim> claims{{490}, {500, Shown::valid}, {501}};
    const auto result = scoring::numbers_group(claims, 500);

    CHECK(result.settled);
    CHECK(result.points == Points{0, 10, 0});
}

TEST_CASE("nobody valid settles with no points", "[scoring][group]") {
    const std::vector<Claim> words{{8, Shown::invalid}, {7, Shown::invalid}};
    const auto letters = scoring::letters_group(words, 9);
    CHECK(letters.settled);
    CHECK(letters.to_show.empty());
    CHECK(letters.points == Points{0, 0});

    const std::vector<Claim> values{{500, Shown::invalid}, {510, Shown::invalid}};
    const auto numbers = scoring::numbers_group(values, 500);
    CHECK(numbers.settled);
    CHECK(numbers.to_show.empty());
    CHECK(numbers.points == Points{0, 0});
}

TEST_CASE("claims more than ten away are never asked", "[scoring][group]") {
    const std::vector<Claim> claims{{511}, {489}, {std::numeric_limits<std::int64_t>::min()}};
    const auto result = scoring::numbers_group(claims, 500);

    CHECK(result.settled);
    CHECK(result.to_show.empty());
    CHECK(result.points == Points{0, 0, 0});
}

TEST_CASE("word claims that cannot score are never asked", "[scoring][group]") {
    const std::vector<Claim> claims{{2}, {10}, {-1}, {std::nullopt}};
    const auto result = scoring::letters_group(claims, 9);

    CHECK(result.settled);
    CHECK(result.to_show.empty());
    CHECK(result.points == Points{0, 0, 0, 0});
}

TEST_CASE("nobody claiming anything settles at once", "[scoring][group]") {
    const std::vector<Claim> claims(3);
    const auto result = scoring::numbers_group(claims, 500);

    CHECK(result.settled);
    CHECK(result.to_show.empty());
    CHECK(result.points == Points{0, 0, 0});

    const auto no_players = scoring::letters_group({}, 9);
    CHECK(no_players.settled);
    CHECK(no_players.points.empty());
}
