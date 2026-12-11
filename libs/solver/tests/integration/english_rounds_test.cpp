// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later

// The generators against the bundled English word list.

#include <countdown/difficulty.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/random.hpp>
#include <countdown/rounds.hpp>

#include <catch2/catch_test_macros.hpp>

#include <cstdint>

using namespace countdown;
using countdown::letters::Dictionary;

TEST_CASE("English conundrums have exactly one solution and never show it", "[rounds][english]") {
    const auto dictionary = Dictionary::load_from_file(COUNTDOWN_DICTIONARY_PATH);
    REQUIRE(dictionary.has_value());
    const ConundrumDeck deck(*dictionary);
    REQUIRE(deck.size() > 1000);

    for (std::uint64_t seed = 0; seed < 1000; ++seed) {
        Random random{seed};
        const auto round = deck.deal(random, Difficulty::normal);
        REQUIRE(round.has_value());
        CAPTURE(seed, round->scramble, round->answer);
        REQUIRE(round->scramble != round->answer);
        REQUIRE(dictionary->match_counts(round->scramble).back() == 1);
        REQUIRE(dictionary->contains(round->answer));
    }
}

TEST_CASE("English letters rounds match the wanted difficulty", "[rounds][english]") {
    const auto dictionary = Dictionary::load_from_file(COUNTDOWN_DICTIONARY_PATH);
    REQUIRE(dictionary.has_value());

    for (const Difficulty difficulty : {Difficulty::easy, Difficulty::normal, Difficulty::hard}) {
        CAPTURE(static_cast<int>(difficulty));
        int matched = 0;
        for (std::uint64_t seed = 0; seed < 100; ++seed) {
            Random random{seed};
            const auto round = generate_letters(*dictionary, random, difficulty);
            REQUIRE(round.has_value());
            const LettersRating rating = rate_letters(*dictionary, round->rack);
            REQUIRE(rating.difficulty == round->difficulty);
            if (rating.difficulty == difficulty && rating.longest >= kShortestAcceptableWord) {
                ++matched;
            }
        }
        CHECK(matched >= 99);
    }
}
