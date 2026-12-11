// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/draw.hpp>
#include <countdown/random.hpp>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <cstdint>
#include <string>
#include <vector>

using namespace countdown::letters;
using countdown::Random;

namespace {

[[nodiscard]] std::vector<Alphabet> bundled_alphabets() {
    return {english_alphabet(), french_alphabet(), german_alphabet(), spanish_alphabet(),
            arabic_alphabet(),  hebrew_alphabet(), yiddish_alphabet()};
}

// Empty if the rack is a legal one for the alphabet, else what is wrong.
[[nodiscard]] std::string what_is_wrong(const Alphabet& alphabet, const std::string& rack) {
    const auto slots = letter_slots(rack, alphabet);
    if (!slots) {
        return "unknown letter";
    }
    if (slots->size() != alphabet.rack_size) {
        return "wrong size";
    }
    std::array<int, kMaxAlphabetSize> used{};
    int vowels = 0;
    for (const char c : *slots) {
        const auto slot = static_cast<std::size_t>(c);
        if (++used[slot] > alphabet.letter_weights[slot]) {
            return "a letter more often than its weight";
        }
        vowels += alphabet.is_vowel[slot] ? 1 : 0;
    }
    const auto& splits = alphabet.vowel_consonant_splits;
    if (!splits.empty() &&
        std::ranges::none_of(splits, [&](const auto& split) { return split.first == vowels; })) {
        return "vowel count outside the splits";
    }
    return "";
}

}  // namespace

TEST_CASE("every drawn rack is legal, for every alphabet", "[draw]") {
    for (const Alphabet& alphabet : bundled_alphabets()) {
        CAPTURE(static_cast<int>(alphabet.id));
        for (std::uint64_t seed = 0; seed < 10000; ++seed) {
            Random random{seed};
            const std::string rack = draw_rack(alphabet, random);
            const std::string problem = what_is_wrong(alphabet, rack);
            if (!problem.empty()) {
                FAIL("seed " << seed << ", rack " << rack << ": " << problem);
            }
        }
    }
    SUCCEED();
}

TEST_CASE("a seed always gives the same rack", "[draw]") {
    for (const Alphabet& alphabet : bundled_alphabets()) {
        Random first{77};
        Random second{77};
        CHECK(draw_rack(alphabet, first) == draw_rack(alphabet, second));
    }
}

TEST_CASE("English racks for fixed seeds are pinned", "[draw]") {
    // Fails if any platform draws differently, or if the drawing changes.
    Random first{1};
    Random second{2};
    CHECK(draw_rack(english_alphabet(), first) == "uwedereac");
    CHECK(draw_rack(english_alphabet(), second) == "horeganlu");
}

TEST_CASE("every sequence of allowed choices ends in a legal rack", "[draw]") {
    for (const Alphabet& alphabet : bundled_alphabets()) {
        if (alphabet.vowel_consonant_splits.empty()) {
            continue;
        }
        CAPTURE(static_cast<int>(alphabet.id));
        // Each bit of `choices` is one choice; where only one kind is allowed it
        // is taken whatever the bit says.
        for (std::uint32_t choices = 0; choices < (1U << alphabet.rack_size); ++choices) {
            RackBuilder builder(alphabet);
            Random random{choices};
            for (std::size_t tile = 0; tile < alphabet.rack_size; ++tile) {
                auto kind = (choices >> tile & 1U) != 0 ? LetterKind::vowel : LetterKind::consonant;
                if (!builder.allows(kind)) {
                    kind = kind == LetterKind::vowel ? LetterKind::consonant : LetterKind::vowel;
                }
                REQUIRE(builder.add(kind, random));
            }
            REQUIRE(builder.complete());
            REQUIRE(what_is_wrong(alphabet, builder.rack()).empty());
        }
    }
}

TEST_CASE("a choice that would make a legal rack impossible is refused", "[draw]") {
    // English allows at most five vowels in nine.
    RackBuilder builder(english_alphabet());
    Random random{5};
    for (int i = 0; i < 5; ++i) {
        REQUIRE(builder.add(LetterKind::vowel, random));
    }
    CHECK_FALSE(builder.allows(LetterKind::vowel));
    CHECK(builder.allows(LetterKind::consonant));
    CHECK_FALSE(builder.add(LetterKind::vowel, random));
    CHECK(builder.tiles().size() == 5);
}

TEST_CASE("filling the rest keeps the chosen tiles and makes a legal rack", "[draw]") {
    for (const Alphabet& alphabet : bundled_alphabets()) {
        CAPTURE(static_cast<int>(alphabet.id));
        for (std::uint64_t seed = 0; seed < 200; ++seed) {
            RackBuilder builder(alphabet);
            Random random{seed};
            // Take up to five consonants first, where the alphabet lets us.
            for (std::uint64_t i = 0; i < seed % 6; ++i) {
                builder.add(LetterKind::consonant, random);
            }
            const std::vector<std::string> chosen = builder.tiles();
            builder.fill(random);
            REQUIRE(builder.complete());
            REQUIRE(what_is_wrong(alphabet, builder.rack()).empty());
            REQUIRE(std::equal(chosen.begin(), chosen.end(), builder.tiles().begin()));
        }
    }
}

TEST_CASE("without a vowel rule there is only filling", "[draw]") {
    RackBuilder builder(hebrew_alphabet());
    Random random{1};
    CHECK_FALSE(builder.allows(LetterKind::vowel));
    CHECK_FALSE(builder.allows(LetterKind::consonant));
    CHECK_FALSE(builder.add(LetterKind::consonant, random));
    builder.fill(random);
    CHECK(builder.complete());
}

TEST_CASE("a full rack takes nothing more", "[draw]") {
    RackBuilder builder(english_alphabet());
    Random random{1};
    builder.fill(random);
    const std::string rack = builder.rack();
    CHECK_FALSE(builder.allows(LetterKind::vowel));
    CHECK_FALSE(builder.allows(LetterKind::consonant));
    builder.fill(random);
    CHECK(builder.rack() == rack);
}
