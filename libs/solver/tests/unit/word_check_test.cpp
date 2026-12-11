// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/conundrum/check.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/check.hpp>
#include <countdown/letters/dictionary.hpp>

#include "utf8_test_support.hpp"

#include <catch2/catch_test_macros.hpp>

#include <string>
#include <string_view>
#include <vector>

using namespace countdown::letters;
using countdown::test::utf8;
namespace conundrum = countdown::conundrum;

namespace {

[[nodiscard]] Dictionary english() {
    return Dictionary::from_words(
        {"at", "cat", "act", "cart", "trace", "crate", "react", "tractor", "zebra"});
}

void check_valid(const Dictionary& dictionary, std::string_view rack, std::string_view word,
                 std::size_t length) {
    const auto result = check_word(dictionary, rack, word, 3);
    REQUIRE(result.has_value());
    CHECK(*result == length);
}

void check_fault(const Dictionary& dictionary, std::string_view rack, std::string_view word,
                 WordFault fault) {
    const auto result = check_word(dictionary, rack, word, 3);
    REQUIRE_FALSE(result.has_value());
    CHECK(result.error() == fault);
}

}  // namespace

TEST_CASE("a word on the rack and in the list is valid, with its length", "[check][letters]") {
    check_valid(english(), "tracexyz", "trace", 5);
    check_valid(english(), "TRACEXYZ", "Crate", 5);
}

TEST_CASE("each reason a word does not count is reported", "[check][letters]") {
    const Dictionary dictionary = english();
    check_fault(dictionary, "traceab", "tra-ce", WordFault::unrecognised_character);
    check_fault(dictionary, "traceab", "cat ", WordFault::unrecognised_character);
    check_fault(dictionary, "traceab", "at", WordFault::too_short);
    check_fault(dictionary, "traceab", "", WordFault::too_short);
    check_fault(dictionary, "traceab", "zebra", WordFault::not_on_rack);
    check_fault(dictionary, "traceab", "tractor", WordFault::not_on_rack);
    check_fault(dictionary, "traceab", "bract", WordFault::not_in_word_list);
}

TEST_CASE("the reasons are tested in a fixed order", "[check][letters]") {
    const Dictionary dictionary = english();
    // Unrecognised beats too short; too short beats not on the rack; not on the
    // rack beats not in the list.
    check_fault(dictionary, "traceab", "7", WordFault::unrecognised_character);
    check_fault(dictionary, "traceab", "zz", WordFault::too_short);
    check_fault(dictionary, "traceab", "zzzz", WordFault::not_on_rack);
}

TEST_CASE("the minimum length is the caller's", "[check][letters]") {
    const Dictionary dictionary = english();
    CHECK(check_word(dictionary, "cart", "at", 1).has_value());
    CHECK(check_word(dictionary, "cart", "cat", 4).error() == WordFault::too_short);
}

TEST_CASE("every word find_matches returns checks as valid", "[check][letters]") {
    const Dictionary dictionary = english();
    const std::string rack = "tractorze";
    const auto matches = dictionary.find_matches(rack, 3);
    REQUIRE(matches.has_value());
    REQUIRE(matches->size() > 3);
    for (const std::string& word : *matches) {
        INFO(word);
        CHECK(check_word(dictionary, rack, word, 3).has_value());
    }
}

TEST_CASE("French accents and ligatures fold", "[check][letters][i18n]") {
    const std::string cafe = utf8({'c', 'a', 'f', 0xE9});
    const std::string soeur = utf8({'s', 0x153, 'u', 'r'});
    const Dictionary french = Dictionary::from_words({cafe, soeur}, french_alphabet());

    check_valid(french, "cafexx", "cafe", 4);
    check_valid(french, "cafexx", cafe, 4);
    check_valid(french, cafe, utf8({'C', 'A', 'F', 0xC9}), 4);
    // œ is two letters, whether it is typed as the ligature or as o and e.
    check_valid(french, "soeur", soeur, 5);
    check_valid(french, "soeur", "soeur", 5);
    check_valid(french, soeur, "soeur", 5);
    check_fault(french, "sourz", "soeur", WordFault::not_on_rack);
}

TEST_CASE("German umlauts are letters of their own", "[check][letters][i18n]") {
    const std::string with_umlaut = utf8({'b', 0xE4, 'r'});  // bär
    const Dictionary german = Dictionary::from_words({with_umlaut}, german_alphabet());

    check_valid(german, utf8({'r', 0xE4, 'b'}), with_umlaut, 3);
    check_fault(german, "rab", with_umlaut, WordFault::not_on_rack);
    check_fault(german, "rab", "bar", WordFault::not_in_word_list);
}

TEST_CASE("Hebrew final forms fold to their base letters", "[check][letters][i18n]") {
    // shalom, spelled with a final mem; the rack and the answer use the plain one.
    const std::string with_final = utf8({0x5E9, 0x5DC, 0x5D5, 0x5DD});
    const std::string with_plain = utf8({0x5E9, 0x5DC, 0x5D5, 0x5DE});
    const Dictionary hebrew = Dictionary::from_words({with_final}, hebrew_alphabet());

    check_valid(hebrew, with_plain, with_final, 4);
    check_valid(hebrew, with_final, with_plain, 4);
}

TEST_CASE("Dictionary::contains compares folded letters", "[check][letters]") {
    const Dictionary french =
        Dictionary::from_words({utf8({'s', 0x153, 'u', 'r'})}, french_alphabet());
    CHECK(french.contains("soeur"));
    CHECK(french.contains("SOEUR"));
    CHECK_FALSE(french.contains("sour"));
    CHECK_FALSE(french.contains(""));
    CHECK_FALSE(french.contains("so3ur"));
}

TEST_CASE("a conundrum answer must use every tile", "[check][conundrum]") {
    const Dictionary dictionary = english();
    const auto right = conundrum::check_answer(dictionary, "ractotr", "tractor");
    REQUIRE(right.has_value());
    CHECK(*right == 7);

    CHECK(conundrum::check_answer(dictionary, "ractotr", "cart").error() == WordFault::too_short);
    CHECK(conundrum::check_answer(dictionary, "ractotr", "tractors").error() ==
          WordFault::not_on_rack);
    CHECK(conundrum::check_answer(dictionary, "ractotr", "rtactor").error() ==
          WordFault::not_in_word_list);
    CHECK(conundrum::check_answer(dictionary, "ractotr", "tr@ctor").error() ==
          WordFault::unrecognised_character);
}

TEST_CASE("any word using every tile answers a conundrum with several", "[check][conundrum]") {
    const Dictionary dictionary = english();
    CHECK(conundrum::check_answer(dictionary, "atecr", "trace").has_value());
    CHECK(conundrum::check_answer(dictionary, "atecr", "crate").has_value());
    CHECK(conundrum::check_answer(dictionary, "atecr", "react").has_value());
}
