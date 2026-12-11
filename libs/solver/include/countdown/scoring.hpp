// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/numbers/operation.hpp>

#include <cstddef>
#include <cstdint>
#include <optional>
#include <span>
#include <vector>

namespace countdown::scoring {

inline constexpr std::size_t kMinimumWordLength = 3;
inline constexpr int kConundrumPoints = 10;

namespace detail {

// Subtracted as unsigned, larger minus smaller, because the signed difference of
// two arbitrary values can overflow.
[[nodiscard]] constexpr std::uint64_t distance(countdown::numbers::Value lhs,
                                               countdown::numbers::Value rhs) noexcept {
    const auto a = static_cast<std::uint64_t>(lhs);
    const auto b = static_cast<std::uint64_t>(rhs);
    return lhs >= rhs ? a - b : b - a;
}

}  // namespace detail

// A word's score: its length, doubled when it uses the whole rack.
[[nodiscard]] constexpr int letters(std::size_t length, std::size_t rack_size) noexcept {
    if (length < kMinimumWordLength || length > rack_size) {
        return 0;
    }
    const int points = static_cast<int>(length);
    return length == rack_size ? 2 * points : points;
}

// A numbers answer's score, by how far it is from the target. No answer scores 0.
[[nodiscard]] constexpr int numbers(std::optional<countdown::numbers::Value> answer,
                                    countdown::numbers::Value target) noexcept {
    if (!answer) {
        return 0;
    }
    const auto away = detail::distance(*answer, target);
    if (away == 0) {
        return 10;
    }
    if (away <= 5) {
        return 7;
    }
    return away <= 10 ? 5 : 0;
}

[[nodiscard]] constexpr int conundrum(bool correct) noexcept {
    return correct ? kConundrumPoints : 0;
}

// The result of checking the answer a player showed. valid means the answer is
// legal and matches what the player declared.
enum class Shown : std::uint8_t {
    not_yet,
    valid,
    invalid,
};

// What one player declared in a Host round: a word length or a number, or
// nullopt for "nothing".
struct Claim {
    std::optional<std::int64_t> declared{};
    Shown shown = Shown::not_yet;
};

struct GroupResult {
    // The players who must show an answer next, in ascending order.
    std::vector<std::size_t> to_show;
    // One entry per claim; all zero until settled.
    std::vector<int> points;
    bool settled = false;
};

// Host scoring, where only the best answer scores. Call again with the updated
// claims after each check until the result is settled.
[[nodiscard]] GroupResult letters_group(std::span<const Claim> claims, std::size_t rack_size);
[[nodiscard]] GroupResult numbers_group(std::span<const Claim> claims,
                                        countdown::numbers::Value target);

}  // namespace countdown::scoring
