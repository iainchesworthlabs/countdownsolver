// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/letters/check.hpp>

#include <countdown/conundrum/check.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/frequencies.hpp>

#include <string>

namespace countdown::letters {

std::expected<std::size_t, WordFault> check_word(const Dictionary& dictionary,
                                                 std::string_view rack, std::string_view word,
                                                 std::size_t minimum_length) {
    const Alphabet& alphabet = dictionary.alphabet();
    const std::optional<std::string> slots = letter_slots(word, alphabet);
    if (!slots) {
        return std::unexpected(WordFault::unrecognised_character);
    }
    if (slots->size() < minimum_length) {
        return std::unexpected(WordFault::too_short);
    }
    if (!covers(frequencies_of(rack, alphabet), frequencies_of(word, alphabet))) {
        return std::unexpected(WordFault::not_on_rack);
    }
    if (!dictionary.contains(word)) {
        return std::unexpected(WordFault::not_in_word_list);
    }
    return slots->size();
}

}  // namespace countdown::letters

namespace countdown::conundrum {

std::expected<std::size_t, letters::WordFault> check_answer(const letters::Dictionary& dictionary,
                                                            std::string_view scramble,
                                                            std::string_view word) {
    const auto tiles = static_cast<std::size_t>(
        letters::letter_count(letters::frequencies_of(scramble, dictionary.alphabet())));
    return letters::check_word(dictionary, scramble, word, tiles);
}

}  // namespace countdown::conundrum
