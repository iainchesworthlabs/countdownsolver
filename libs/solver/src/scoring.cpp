// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/scoring.hpp>

#include <algorithm>

namespace countdown::scoring {
namespace {

// Reduces both round types to one ranking. Points alone cannot order claims,
// because several distances from a target share a score.
struct Standing {
    std::uint64_t rank = 0;  // lower is better
    int points = 0;          // if the answer is valid; 0 means never asked
};

GroupResult settle(std::span<const Claim> claims, std::span<const Standing> standings) {
    GroupResult result;
    result.points.assign(claims.size(), 0);

    std::vector<std::size_t> order;
    for (std::size_t i = 0; i < claims.size(); ++i) {
        if (standings[i].points > 0) {
            order.push_back(i);
        }
    }
    // Stable, so players at the same level stay in ascending order.
    std::ranges::stable_sort(order, {}, [&](std::size_t i) { return standings[i].rank; });

    for (auto first = order.begin(); first != order.end();) {
        const auto last = std::find_if(first, order.end(), [&](std::size_t i) {
            return standings[i].rank != standings[*first].rank;
        });

        for (auto it = first; it != last; ++it) {
            if (claims[*it].shown == Shown::not_yet) {
                result.to_show.push_back(*it);
            }
        }
        if (!result.to_show.empty()) {
            return result;
        }

        bool any_valid = false;
        for (auto it = first; it != last; ++it) {
            if (claims[*it].shown == Shown::valid) {
                result.points[*it] = standings[*it].points;
                any_valid = true;
            }
        }
        if (any_valid) {
            break;
        }
        first = last;
    }

    result.settled = true;
    return result;
}

}  // namespace

GroupResult letters_group(std::span<const Claim> claims, std::size_t rack_size) {
    std::vector<Standing> standings(claims.size());
    for (std::size_t i = 0; i < claims.size(); ++i) {
        const auto declared = claims[i].declared;
        if (!declared || *declared < 0) {
            continue;
        }
        const auto length = static_cast<std::uint64_t>(*declared);
        if (length > rack_size) {
            continue;
        }
        standings[i] = {.rank = rack_size - length,
                        .points = letters(static_cast<std::size_t>(length), rack_size)};
    }
    return settle(claims, standings);
}

GroupResult numbers_group(std::span<const Claim> claims, countdown::numbers::Value target) {
    std::vector<Standing> standings(claims.size());
    for (std::size_t i = 0; i < claims.size(); ++i) {
        const auto declared = claims[i].declared;
        if (!declared) {
            continue;
        }
        standings[i] = {.rank = detail::distance(*declared, target),
                        .points = numbers(*declared, target)};
    }
    return settle(claims, standings);
}

}  // namespace countdown::scoring
