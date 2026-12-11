// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/numbers/operation.hpp>
#include <countdown/numbers/solution.hpp>

#include <cstddef>
#include <expected>
#include <span>
#include <vector>

namespace countdown::numbers {

// One step of a player's working, as entered: two numbers and an operator. The
// result is not taken from the player; the check works it out.
struct Move {
    Value lhs{};
    Op op{};
    Value rhs{};

    [[nodiscard]] friend bool operator==(const Move&, const Move&) = default;
};

enum class AnswerFault {
    number_not_available,  // not a tile or earlier result, or already used
    result_not_positive,
    division_not_exact,
    result_too_large,
    declared_not_available,  // the working is sound but does not leave the declared number
};

struct AnswerFailure {
    // The index of the first bad step. For declared_not_available it is the
    // number of steps, since every step was accepted.
    std::size_t step = 0;
    AnswerFault fault{};

    [[nodiscard]] friend bool operator==(const AnswerFailure&, const AnswerFailure&) = default;
};

// Checks a numbers answer: each move uses two numbers available at that point
// (a tile or an earlier result, each once) and obeys apply(), and `declared` is
// available at the end. Returns `declared`, or the first thing wrong. A
// declared tile with no moves is a valid answer. Tiles that are not positive
// are never available.
[[nodiscard]] std::expected<Value, AnswerFailure> check_answer(std::span<const int> tiles,
                                                               std::span<const Move> moves,
                                                               Value declared);

// The moves that make up a solution, for checking or replaying it.
[[nodiscard]] std::vector<Move> moves_of(const Solution& solution);

}  // namespace countdown::numbers
