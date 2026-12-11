// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/difficulty.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/letters/draw.hpp>
#include <countdown/numbers/check.hpp>
#include <countdown/numbers/search.hpp>
#include <countdown/random.hpp>
#include <countdown/rounds.hpp>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <cstdint>
#include <stop_token>
#include <string>
#include <vector>

using namespace countdown;
using countdown::letters::Dictionary;

namespace {

constexpr std::array<Difficulty, 3> kDifficulties{Difficulty::easy, Difficulty::normal,
                                                  Difficulty::hard};

[[nodiscard]] bool legal_tiles(const std::vector<int>& tiles, int large_count) {
    if (tiles.size() != 6) {
        return false;
    }
    int large = 0;
    for (const int tile : tiles) {
        const auto copies = std::ranges::count(tiles, tile);
        if (tile == 25 || tile == 50 || tile == 75 || tile == 100) {
            ++large;
            if (copies > 1) {
                return false;
            }
        } else if (tile < 1 || tile > 10 || copies > 2) {
            return false;
        }
    }
    return large == large_count;
}

void check_solvable(const NumbersRound& round) {
    REQUIRE(round.target >= 101);
    REQUIRE(round.target <= 999);
    const auto best = numbers::best_solution(round.tiles, round.target);
    REQUIRE(best.has_value());
    REQUIRE(best->value() == round.target);
    REQUIRE(static_cast<int>(best->steps().size()) == round.fewest_steps);
    REQUIRE(round.fewest_steps >= 2);
    REQUIRE(numbers_difficulty(round.fewest_steps) == round.difficulty);
    REQUIRE(numbers::check_answer(round.tiles, numbers::moves_of(*best), round.target).has_value());
}

}  // namespace

TEST_CASE("generated numbers rounds are legal and exactly solvable", "[rounds][numbers]") {
    for (std::uint64_t seed = 0; seed < 5; ++seed) {
        for (int large = 0; large <= 4; ++large) {
            for (const Difficulty difficulty : kDifficulties) {
                CAPTURE(seed, large, static_cast<int>(difficulty));
                Random random{seed};
                const auto round = generate_numbers(random, large, difficulty);
                REQUIRE(round.has_value());
                CHECK(legal_tiles(round->tiles, large));
                CHECK(round->difficulty == difficulty);
                check_solvable(*round);
            }
        }
    }
}

TEST_CASE("a random large count takes every value", "[rounds][numbers]") {
    std::array<bool, 5> seen{};
    for (std::uint64_t seed = 0; seed < 60; ++seed) {
        Random random{seed};
        const auto round = generate_numbers(random, std::nullopt, Difficulty::easy);
        REQUIRE(round.has_value());
        const auto large = std::ranges::count_if(round->tiles, [](int t) { return t > 10; });
        REQUIRE(legal_tiles(round->tiles, static_cast<int>(large)));
        seen.at(static_cast<std::size_t>(large)) = true;
    }
    CHECK(std::ranges::all_of(seen, [](bool b) { return b; }));
}

TEST_CASE("a seed always gives the same numbers round", "[rounds][numbers]") {
    Random first{123};
    Random second{123};
    const auto a = generate_numbers(first, 2, Difficulty::normal);
    const auto b = generate_numbers(second, 2, Difficulty::normal);
    REQUIRE(a.has_value());
    CHECK(a == b);
}

TEST_CASE("an impossible large count is refused", "[rounds][numbers]") {
    Random random{0};
    CHECK(generate_numbers(random, 5, Difficulty::easy).error() == SolveError::count_out_of_range);
    CHECK(generate_numbers(random, -1, Difficulty::easy).error() == SolveError::count_out_of_range);
}

TEST_CASE("a target can be picked for tiles the player chose", "[rounds][numbers]") {
    const std::vector<int> tiles{100, 75, 6, 4, 3, 2};
    Random random{9};
    const auto round = generate_target(random, tiles, Difficulty::normal);
    REQUIRE(round.has_value());
    CHECK(round->tiles == tiles);
    CHECK(round->difficulty == Difficulty::normal);
    check_solvable(*round);
}

TEST_CASE("chosen tiles fall back to the nearest difficulty, easier first", "[rounds][numbers]") {
    Random random{4};
    SECTION("three tiles never need four steps, so hard becomes easy") {
        const auto round = generate_target(random, std::vector<int>{100, 3, 2}, Difficulty::hard);
        REQUIRE(round.has_value());
        CHECK(round->difficulty == Difficulty::easy);
        check_solvable(*round);
    }
    SECTION("and so does normal") {
        const auto round = generate_target(random, std::vector<int>{100, 3, 2}, Difficulty::normal);
        REQUIRE(round.has_value());
        CHECK(round->difficulty == Difficulty::easy);
    }
}

TEST_CASE("tiles that reach no target give an error", "[rounds][numbers]") {
    Random random{0};
    CHECK(generate_target(random, std::vector<int>{1, 1, 1, 1, 1, 1}, Difficulty::easy).error() ==
          SolveError::no_solution);
    // 100 and 1 make 101, but only in one step, and a generated round needs two.
    CHECK(generate_target(random, std::vector<int>{100, 1}, Difficulty::easy).error() ==
          SolveError::no_solution);
    CHECK(generate_target(random, std::vector<int>{}, Difficulty::easy).error() ==
          SolveError::empty_input);
}

TEST_CASE("a conundrum word has no anagram in the list", "[rounds][conundrum]") {
    // "triangles"/"integrals" are anagrams of each other, so neither qualifies;
    // "aaaaaaaaa" cannot be scrambled.
    const Dictionary dictionary =
        Dictionary::from_words({"triangles", "integrals", "aaaaaaaaa", "adventure", "short"});
    const ConundrumDeck deck(dictionary);
    CHECK(deck.size() == 1);
    for (std::uint64_t seed = 0; seed < 100; ++seed) {
        Random random{seed};
        const auto round = deck.deal(random, Difficulty::normal);
        REQUIRE(round.has_value());
        CHECK(round->answer == "adventure");
        CHECK(round->scramble != "adventure");
        CHECK(round->difficulty ==
              rate_conundrum(dictionary.alphabet(), "adventure", round->scramble));
    }
}

TEST_CASE("a conundrum matches the wanted difficulty", "[rounds][conundrum]") {
    const Dictionary dictionary = Dictionary::from_words({"adventure"});
    for (const Difficulty difficulty : kDifficulties) {
        Random random{8};
        const auto round = generate_conundrum(dictionary, random, difficulty);
        REQUIRE(round.has_value());
        CHECK(round->difficulty == difficulty);
    }
}

TEST_CASE("a word that cannot be scrambled to the difficulty is still dealt",
          "[rounds][conundrum]") {
    // Eight a's and a b: every scramble keeps a run of at least four, so none is
    // hard.
    const Dictionary dictionary = Dictionary::from_words({"aaaaaaaab"});
    Random random{2};
    const auto round = generate_conundrum(dictionary, random, Difficulty::hard);
    REQUIRE(round.has_value());
    CHECK(round->scramble != "aaaaaaaab");
    CHECK(round->difficulty == Difficulty::easy);
}

TEST_CASE("a list with nothing to scramble gives an error", "[rounds][conundrum]") {
    Random random{0};
    for (const auto& words :
         {std::vector<std::string>{"short"}, std::vector<std::string>{"aaaaaaaaa"},
          std::vector<std::string>{"triangles", "integrals"}}) {
        CHECK(generate_conundrum(Dictionary::from_words(words), random, Difficulty::easy).error() ==
              SolveError::no_solution);
    }
}

TEST_CASE("a list that can satisfy nothing still returns a letters round", "[rounds][letters]") {
    const Dictionary dictionary = Dictionary::from_words({"a"});
    Random random{1};
    const auto round = generate_letters(dictionary, random, Difficulty::easy);
    REQUIRE(round.has_value());
    CHECK(round->difficulty == Difficulty::hard);
    CHECK(round->rack.size() == 9);

    // It is the 200th rack drawn.
    Random again{1};
    std::string last;
    for (int i = 0; i < kLettersAttempts; ++i) {
        last = letters::draw_rack(dictionary.alphabet(), again);
    }
    CHECK(round->rack == last);
}

TEST_CASE("generators asked to stop report that they were cancelled", "[rounds]") {
    std::stop_source source;
    source.request_stop();
    const Dictionary dictionary = Dictionary::from_words({"adventure"});
    Random random{0};
    CHECK(generate_letters(dictionary, random, Difficulty::easy, source.get_token()).error() ==
          SolveError::cancelled);
    CHECK(generate_numbers(random, 1, Difficulty::easy, source.get_token()).error() ==
          SolveError::cancelled);
    CHECK(generate_target(random, std::vector<int>{100, 3, 2}, Difficulty::easy, source.get_token())
              .error() == SolveError::cancelled);
    CHECK(generate_conundrum(dictionary, random, Difficulty::easy, source.get_token()).error() ==
          SolveError::cancelled);
    CHECK(ConundrumDeck(dictionary).deal(random, Difficulty::easy, source.get_token()).error() ==
          SolveError::cancelled);
}
