// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/error.hpp>
#include <countdown/numbers/solution.hpp>

#include <array>
#include <cstddef>
#include <limits>
#include <optional>
#include <span>
#include <stop_token>
#include <vector>

// The numbers search the game modes use. It lives beside NumbersGame::solve,
// which keeps its own search and its own results.
//
// All of these take one to six tiles of 1 to 100 and report SolveError as
// NumbersGame does, or SolveError::cancelled once `stop` is requested. A
// solution found here never has a step whose result it does not use.

namespace countdown::numbers {

inline constexpr int kLowestGeneratedTarget = 101;
inline constexpr int kHighestTarget = 999;

// A shortest way to the target (100 to 999), or, if it cannot be reached, to a
// closest value.
[[nodiscard]] Result<Solution> best_solution(std::span<const int> tiles, int target,
                                             const std::stop_token& stop = {});

struct Solutions {
    // Fewest steps first; the order is the same on every run and platform.
    std::vector<Solution> solutions;
    // How many distinct solutions there are, however many were asked for.
    std::size_t total = 0;
    // How far they are from the target: 0 when it can be reached.
    Value distance = 0;
};

inline constexpr std::size_t kAllSolutions = std::numeric_limits<std::size_t>::max();

// Every distinct way to reach the target, or, if it cannot be reached, every
// distinct way to reach the closest values (which may be one above and one
// below). Returns at most `limit` of them, the shortest.
//
// Two solutions are the same when their expressions are equal once each chain
// of additions and subtractions is taken as the terms added and the terms
// subtracted, each chain of multiplications and divisions likewise, and tiles
// are compared by value: (25 + 5) - 3 is (25 - 3) + 5.
[[nodiscard]] Result<Solutions> all_solutions(std::span<const int> tiles, int target,
                                              std::size_t limit = kAllSolutions,
                                              const std::stop_token& stop = {});

// Entry i is the fewest steps that make kLowestGeneratedTarget + i exactly, or
// nullopt if the tiles cannot make it.
using FewestSteps = std::array<std::optional<int>, kHighestTarget - kLowestGeneratedTarget + 1>;

[[nodiscard]] Result<FewestSteps> fewest_steps(std::span<const int> tiles,
                                               const std::stop_token& stop = {});

}  // namespace countdown::numbers
