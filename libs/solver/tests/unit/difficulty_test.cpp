// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/difficulty.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/numbers/search.hpp>
#include <countdown/random.hpp>

#include "utf8_test_support.hpp"

#include <catch2/catch_test_macros.hpp>

#include <cstddef>
#include <stop_token>
#include <string>
#include <vector>

using namespace countdown;
using countdown::letters::Dictionary;
using countdown::test::utf8;

namespace {

// `count` different words of `length` letters, all spelled from a to i.
[[nodiscard]] std::vector<std::string> words_of(std::size_t length, std::size_t count) {
    std::vector<std::string> words;
    const std::string letters = "abcdefghi";
    for (std::size_t start = 0; words.size() < count; ++start) {
        std::string word;
        for (std::size_t i = 0; i < length; ++i) {
            // Rotations, forwards then backwards, give distinct spellings.
            const std::size_t offset = start < letters.size() ? i : letters.size() - i;
            word += letters[(start + offset) % letters.size()];
        }
        words.push_back(word);
    }
    return words;
}

[[nodiscard]] LettersRating rating_with(std::size_t longest, std::size_t at_longest,
                                        std::size_t one_shorter) {
    std::vector<std::string> words = words_of(longest, at_longest);
    const auto shorter = words_of(longest - 1, one_shorter);
    words.insert(words.end(), shorter.begin(), shorter.end());
    // Two shorter still, which must not be counted.
    words.emplace_back("ab");
    words.emplace_back("abc");
    return rate_letters(Dictionary::from_words(words), "abcdefghi");
}

}  // namespace

TEST_CASE("letters bands match the table on both sides of each boundary", "[difficulty]") {
    STATIC_REQUIRE(letters_difficulty(7, 10) == Difficulty::easy);
    STATIC_REQUIRE(letters_difficulty(9, 100) == Difficulty::easy);
    STATIC_REQUIRE(letters_difficulty(6, 10) == Difficulty::normal);
    STATIC_REQUIRE(letters_difficulty(7, 9) == Difficulty::normal);
    STATIC_REQUIRE(letters_difficulty(6, 4) == Difficulty::normal);
    STATIC_REQUIRE(letters_difficulty(5, 100) == Difficulty::hard);
    STATIC_REQUIRE(letters_difficulty(9, 3) == Difficulty::hard);
    STATIC_REQUIRE(letters_difficulty(0, 0) == Difficulty::hard);
}

TEST_CASE("a rack is rated by its longest words and those one shorter", "[difficulty]") {
    const LettersRating easy = rating_with(7, 4, 6);
    CHECK(easy.longest == 7);
    CHECK(easy.words == 10);
    CHECK(easy.difficulty == Difficulty::easy);

    CHECK(rating_with(7, 4, 5).difficulty == Difficulty::normal);
    CHECK(rating_with(7, 1, 2).difficulty == Difficulty::hard);
    CHECK(rating_with(5, 5, 6).difficulty == Difficulty::hard);
    CHECK(rating_with(6, 2, 3).difficulty == Difficulty::normal);
}

TEST_CASE("a rack that makes no word is rated hard", "[difficulty]") {
    const LettersRating rating = rate_letters(Dictionary::from_words({"zebra"}), "aaaa");
    CHECK(rating.longest == 0);
    CHECK(rating.words == 0);
    CHECK(rating.difficulty == Difficulty::hard);
    CHECK(rate_letters(Dictionary::from_words({}), "abc").longest == 0);
    CHECK(rate_letters(Dictionary::from_words({"a"}), "").longest == 0);
}

TEST_CASE("match_counts counts the words a rack makes by length", "[difficulty][letters]") {
    const Dictionary dictionary =
        Dictionary::from_words({"a", "at", "ta", "cat", "act", "cart", "dog"});
    const auto counts = dictionary.match_counts("tacr");
    REQUIRE(counts.size() == 5);  // lengths 0 to 4
    CHECK(counts == std::vector<std::size_t>{0, 1, 2, 2, 1});
    // The same words find_matches lists.
    CHECK(dictionary.find_matches("tacr")->size() == 6);
}

TEST_CASE("numbers bands follow the fewest steps", "[difficulty]") {
    STATIC_REQUIRE(numbers_difficulty(0) == Difficulty::easy);
    STATIC_REQUIRE(numbers_difficulty(3) == Difficulty::easy);
    STATIC_REQUIRE(numbers_difficulty(4) == Difficulty::normal);
    STATIC_REQUIRE(numbers_difficulty(5) == Difficulty::hard);
}

TEST_CASE("numbers ratings agree with the shortest solution", "[difficulty]") {
    Random random{3};
    const std::vector<int> tiles{75, 50, 2, 3, 8, 7};
    for (int round = 0; round < 10; ++round) {
        const int target = 101 + static_cast<int>(random.below(899));
        CAPTURE(target);
        const auto rating = rate_numbers(tiles, target);
        const auto all = numbers::all_solutions(tiles, target, 1);
        REQUIRE(rating.has_value());
        REQUIRE(all.has_value());
        if (all->distance != 0) {
            CHECK_FALSE(rating->has_value());
            continue;
        }
        REQUIRE(rating->has_value());
        const int steps = static_cast<int>(all->solutions.front().steps().size());
        CHECK((*rating)->fewest_steps == steps);
        CHECK((*rating)->difficulty == numbers_difficulty(steps));
    }
}

TEST_CASE("a numbers round with no exact solution has no rating", "[difficulty]") {
    const auto rating = rate_numbers(std::vector<int>{1, 1}, 500);
    REQUIRE(rating.has_value());
    CHECK_FALSE(rating->has_value());
}

TEST_CASE("rating numbers reports the search's errors", "[difficulty]") {
    CHECK(rate_numbers(std::vector<int>{}, 500).error() == SolveError::empty_input);
    std::stop_source source;
    source.request_stop();
    CHECK(rate_numbers(std::vector<int>{1, 2, 3}, 500, source.get_token()).error() ==
          SolveError::cancelled);
}

TEST_CASE("conundrum bands follow the longest unbroken run", "[difficulty]") {
    const auto english = letters::english_alphabet();
    // "vent" survives.
    CHECK(rate_conundrum(english, "adventure", "uventrdae") == Difficulty::easy);
    // The whole word is a run of its own length.
    CHECK(rate_conundrum(english, "adventure", "adventure") == Difficulty::easy);
    // Only "en" survives.
    CHECK(rate_conundrum(english, "adventure", "tenaudrve") == Difficulty::normal);
    // Written backwards, no two neighbours survive.
    CHECK(rate_conundrum(english, "adventure", "erutnevda") == Difficulty::hard);
    CHECK(rate_conundrum(english, "ADVENTURE", "uventrdae") == Difficulty::easy);
}

TEST_CASE("conundrum runs are counted in folded letters", "[difficulty]") {
    // œu is three letters, o e u, so keeping it whole is a run of three.
    const std::string answer = utf8({'m', 0x153, 'u', 'r', 's'});
    CHECK(rate_conundrum(letters::french_alphabet(), answer, "rsoeum") == Difficulty::easy);
}
