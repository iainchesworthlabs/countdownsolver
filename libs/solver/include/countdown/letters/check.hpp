// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/letters/dictionary.hpp>

#include <cstddef>
#include <expected>
#include <string_view>

namespace countdown::letters {

// Why a word does not count. The checks are made in this order and the first
// that fails is the one reported.
enum class WordFault {
    unrecognised_character,  // not a letter of the dictionary's alphabet
    too_short,
    not_on_rack,  // needs a letter the rack does not have, or more of one
    not_in_word_list,
};

// Checks `word` as an answer to a letters round dealt `rack`. Both the word and
// the word list are compared as folded letters, so the length returned for a
// valid word is its folded length (French "œuf" is four letters).
[[nodiscard]] std::expected<std::size_t, WordFault> check_word(const Dictionary& dictionary,
                                                               std::string_view rack,
                                                               std::string_view word,
                                                               std::size_t minimum_length);

}  // namespace countdown::letters
