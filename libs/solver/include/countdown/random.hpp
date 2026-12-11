// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <cstddef>
#include <cstdint>
#include <ranges>
#include <utility>

namespace countdown {

// The library's only source of randomness: SplitMix64, seeded by the caller.
//
// The same seed gives the same sequence on every compiler and platform, which
// the Daily set relies on. For that reason nothing built on this uses the
// standard library's distributions or std::shuffle, whose output differs
// between standard libraries; use below() and shuffle() instead. Changing any
// of the three changes every Daily set.
class Random {
public:
    constexpr explicit Random(std::uint64_t seed) noexcept : state_(seed) {}

    // The next 64 bits of the sequence.
    constexpr std::uint64_t next() noexcept {
        state_ += 0x9E3779B97F4A7C15ULL;
        std::uint64_t z = state_;
        z = (z ^ (z >> 30U)) * 0xBF58476D1CE4E5B9ULL;
        z = (z ^ (z >> 27U)) * 0x94D049BB133111EBULL;
        return z ^ (z >> 31U);
    }

    // A uniform integer in [0, bound): draws until the value is at least
    // 2^64 mod bound, then reduces it. A bound of 0 has no value to return and
    // gives 0 without drawing.
    constexpr std::uint64_t below(std::uint64_t bound) noexcept {
        if (bound == 0) {
            return 0;
        }
        const std::uint64_t threshold = (std::uint64_t{0} - bound) % bound;
        std::uint64_t value = next();
        while (value < threshold) {
            value = next();
        }
        return value % bound;
    }

    // Fisher-Yates from the back: for i from size-1 down to 1, swaps element i
    // with element below(i + 1).
    template <std::ranges::random_access_range Range>
        requires std::ranges::sized_range<Range>
    constexpr void shuffle(Range&& range) noexcept(
        noexcept(std::ranges::swap(*std::ranges::begin(range), *std::ranges::begin(range)))) {
        const auto first = std::ranges::begin(range);
        using Offset = std::ranges::range_difference_t<Range>;
        for (auto i = static_cast<std::size_t>(std::ranges::size(range)); i > 1; --i) {
            const auto j = static_cast<std::size_t>(below(i));
            std::ranges::swap(first[static_cast<Offset>(i - 1)], first[static_cast<Offset>(j)]);
        }
    }

private:
    std::uint64_t state_;
};

}  // namespace countdown
