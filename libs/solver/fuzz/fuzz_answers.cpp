// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/conundrum/check.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/check.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/numbers/check.hpp>

#include <algorithm>
#include <array>
#include <cstddef>
#include <cstdint>
#include <cstdlib>
#include <string_view>
#include <vector>

// Fuzzes the two answer checks, which take whatever a player typed.

namespace {

// French, for its ligatures: one character of input can be two letters.
const countdown::letters::Dictionary& fuzz_dictionary() {
    static const countdown::letters::Dictionary dictionary =
        countdown::letters::Dictionary::from_words(
            {"cat", "act", "trace", "crate", "tractor", "soeur", "auction"},
            countdown::letters::french_alphabet());
    return dictionary;
}

void fuzz_word(std::string_view input) {
    // The rack is everything before the first newline, the answer what follows.
    const std::size_t split = std::min(input.find('\n'), input.size());
    const std::string_view rack = input.substr(0, split);
    const std::string_view word = input.substr(std::min(split + 1, input.size()));

    static_cast<void>(countdown::letters::check_word(fuzz_dictionary(), rack, word, 3));
    static_cast<void>(countdown::conundrum::check_answer(fuzz_dictionary(), rack, word));
}

// Three bytes a move: two operands and an operator. An operand picks one of the
// numbers on the table, or is used as it is, so that both accepted and refused
// moves are reached.
void fuzz_numbers(const std::uint8_t* data, std::size_t size) {
    using countdown::numbers::Move;
    using countdown::numbers::Op;
    using countdown::numbers::Value;

    constexpr std::array<int, 6> tiles{100, 75, 10, 7, 3, 1};
    std::vector<Value> table(tiles.begin(), tiles.end());
    std::vector<Move> moves;
    const auto operand = [&table](std::uint8_t byte) -> Value {
        return byte < 128 ? table[byte % table.size()] : Value{byte} - 192;
    };
    for (std::size_t i = 0; i + 3 <= size && moves.size() < 32; i += 3) {
        const Move move{operand(data[i]), static_cast<Op>(data[i + 1] % 4), operand(data[i + 2])};
        moves.push_back(move);
        // Only positive numbers are ever on the table, and apply() is only
        // defined for them: check_answer refuses anything else before using it.
        if (move.lhs <= 0 || move.rhs <= 0) {
            continue;
        }
        if (const auto result = countdown::numbers::apply(move.op, move.lhs, move.rhs)) {
            table.push_back(*result);
        }
    }

    const Value declared = table.back();
    const auto checked = countdown::numbers::check_answer(tiles, moves, declared);
    if (checked && *checked != declared) {
        std::abort();  // a valid answer is always the declared number
    }
}

}  // namespace

extern "C" int LLVMFuzzerTestOneInput(const std::uint8_t* data, std::size_t size) {
    if (size == 0 || size > 256) {
        return 0;
    }
    if (data[0] % 2 == 0) {
        fuzz_word({reinterpret_cast<const char*>(data) + 1, size - 1});
    } else {
        fuzz_numbers(data + 1, size - 1);
    }
    return 0;
}
