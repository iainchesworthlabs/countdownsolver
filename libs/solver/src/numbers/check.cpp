// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/numbers/check.hpp>

#include <countdown/detail/ranges_compat.hpp>

#include <algorithm>

namespace countdown::numbers {
namespace {

// Removes one instance of `value`; false when there is none.
[[nodiscard]] bool take(std::vector<Value>& available, Value value) {
    const auto found = std::ranges::find(available, value);
    if (found == available.end()) {
        return false;
    }
    available.erase(found);
    return true;
}

[[nodiscard]] AnswerFault fault_of(SolveError error) noexcept {
    if (error == SolveError::division_not_exact) {
        return AnswerFault::division_not_exact;
    }
    if (error == SolveError::arithmetic_overflow) {
        return AnswerFault::result_too_large;
    }
    return AnswerFault::result_not_positive;
}

}  // namespace

std::expected<Value, AnswerFailure> check_answer(std::span<const int> tiles,
                                                 std::span<const Move> moves, Value declared) {
    std::vector<Value> available;
    available.reserve(tiles.size());
    for (const int tile : tiles) {
        if (tile > 0) {
            available.push_back(tile);
        }
    }

    for (const auto [index, move] : countdown::detail::enumerate(moves)) {
        const auto step = static_cast<std::size_t>(index);
        if (!take(available, move.lhs) || !take(available, move.rhs)) {
            return std::unexpected(AnswerFailure{step, AnswerFault::number_not_available});
        }
        const Result<Value> result = apply(move.op, move.lhs, move.rhs);
        if (!result) {
            return std::unexpected(AnswerFailure{step, fault_of(result.error())});
        }
        available.push_back(*result);
    }

    if (std::ranges::find(available, declared) == available.end()) {
        return std::unexpected(AnswerFailure{moves.size(), AnswerFault::declared_not_available});
    }
    return declared;
}

std::vector<Move> moves_of(const Solution& solution) {
    std::vector<Move> moves;
    moves.reserve(solution.steps().size());
    for (const Step& step : solution.steps()) {
        moves.push_back(Move{step.lhs, step.op, step.rhs});
    }
    return moves;
}

}  // namespace countdown::numbers
