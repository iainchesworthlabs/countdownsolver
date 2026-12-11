// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/letters/alphabet.hpp>
#include <countdown/random.hpp>

#include <cstddef>
#include <string>
#include <vector>

// Drawing letters. The pool holds each letter as many times as its weight in the
// alphabet, and tiles are drawn without replacement. Letters are returned as the
// alphabet's own display glyphs, in lower case.

namespace countdown::letters {

enum class LetterKind {
    vowel,
    consonant,
};

// A whole rack at once. Where the alphabet has a vowel rule, the rack follows
// one of its splits. The same state of `random` always gives the same rack.
[[nodiscard]] std::string draw_rack(const Alphabet& alphabet, Random& random);

// A rack the player builds a tile at a time, choosing vowel or consonant. It can
// never reach a rack the alphabet's vowel rule forbids. An alphabet without a
// vowel rule allows neither choice, and can only be filled.
class RackBuilder {
public:
    explicit RackBuilder(const Alphabet& alphabet);

    [[nodiscard]] bool allows(LetterKind kind) const;

    // Draws one tile of that kind. Returns false, drawing nothing, if the choice
    // is not allowed.
    bool add(LetterKind kind, Random& random);

    // Draws the rest of the rack at random.
    void fill(Random& random);

    [[nodiscard]] bool complete() const noexcept { return tiles_.size() >= rack_size_; }

    // The tiles drawn so far, one glyph each, in the order drawn.
    [[nodiscard]] const std::vector<std::string>& tiles() const noexcept { return tiles_; }
    // The same as one string.
    [[nodiscard]] std::string rack() const;

private:
    void take(std::vector<int>& pool, Random& random, std::vector<int>& into);

    std::vector<std::string> glyphs_;
    std::vector<std::pair<int, int>> splits_;  // {vowels, consonants}
    std::size_t rack_size_;
    // Without a vowel rule every tile is in consonants_.
    std::vector<int> vowel_pool_;
    std::vector<int> consonant_pool_;
    std::vector<std::string> tiles_;
    int vowels_ = 0;
    int consonants_ = 0;
};

}  // namespace countdown::letters
