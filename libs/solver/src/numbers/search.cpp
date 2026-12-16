// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/numbers/search.hpp>

#include <countdown/numbers/operation.hpp>

#include <algorithm>
#include <bit>
#include <cstdint>
#include <unordered_set>
#include <utility>

namespace countdown::numbers {
namespace {

constexpr std::size_t kMaxTiles = 6;
constexpr int kMaxTileValue = 100;
constexpr int kLowestTarget = 100;

// A set of tiles, one bit each.
using Mask = std::uint32_t;

[[nodiscard]] Result<std::vector<int>> checked_tiles(std::span<const int> tiles) {
    if (tiles.empty()) {
        return std::unexpected(SolveError::empty_input);
    }
    if (tiles.size() > kMaxTiles) {
        return std::unexpected(SolveError::count_out_of_range);
    }
    if (std::ranges::any_of(tiles, [](int n) { return n <= 0 || n > kMaxTileValue; })) {
        return std::unexpected(SolveError::number_out_of_range);
    }
    // Largest first, so that the order the tiles were dealt in changes nothing.
    std::vector<int> sorted(tiles.begin(), tiles.end());
    std::ranges::sort(sorted, std::ranges::greater{});
    return sorted;
}

// --- Which values each set of tiles can make ---------------------------------

// One value that a set of tiles makes using all of them, and one way to make it.
struct Made {
    Value value{};
    Value lhs{};
    Value rhs{};
    Mask lhs_tiles{};  // the tiles that made lhs; the rest of the set made rhs
    Op op{};
};

// For every set of tiles, the distinct values it makes, in ascending order.
using ValueTable = std::vector<std::vector<Made>>;

void combine(const Made& a, Mask a_tiles, const Made& b, Mask b_tiles, std::vector<Made>& out) {
    const bool a_is_larger = a.value >= b.value;
    const Value large = a_is_larger ? a.value : b.value;
    const Value small = a_is_larger ? b.value : a.value;
    const Mask large_tiles = a_is_larger ? a_tiles : b_tiles;

    out.push_back(Made{large + small, large, small, large_tiles, Op::add});
    out.push_back(Made{large * small, large, small, large_tiles, Op::multiply});
    if (large > small) {
        out.push_back(Made{large - small, large, small, large_tiles, Op::subtract});
    }
    if (large % small == 0) {
        out.push_back(Made{large / small, large, small, large_tiles, Op::divide});
    }
}

[[nodiscard]] Result<ValueTable> value_table(const std::vector<int>& tiles,
                                             const std::stop_token& stop) {
    const Mask sets = Mask{1} << tiles.size();
    ValueTable table(sets);
    for (std::size_t i = 0; i < tiles.size(); ++i) {
        const Mask only_this_tile = Mask{1} << i;
        table[only_this_tile] = {Made{tiles[i], 0, 0, 0, Op::add}};
    }

    // Every subset of a set is a smaller number, so ascending order has the
    // parts ready before the whole.
    for (Mask set = 1; set < sets; ++set) {
        if (std::has_single_bit(set)) {
            continue;
        }
        std::vector<Made>& made = table[set];
        for (Mask part = (set - 1) & set; part != 0; part = (part - 1) & set) {
            const Mask rest = set ^ part;
            if (part < rest) {
                continue;  // each split once
            }
            for (const Made& a : table[part]) {
                if (stop.stop_requested()) {
                    return std::unexpected(SolveError::cancelled);
                }
                for (const Made& b : table[rest]) {
                    combine(a, part, b, rest, made);
                }
            }
        }
        // Stable, so which way of making a value is kept does not depend on the
        // standard library.
        std::ranges::stable_sort(made, {}, &Made::value);
        const auto repeats = std::ranges::unique(made, {}, &Made::value);
        made.erase(repeats.begin(), repeats.end());
    }
    return table;
}

void append_steps(const ValueTable& table, Mask set, Value value, std::vector<Step>& steps) {
    if (std::has_single_bit(set)) {
        return;
    }
    const Made& made = *std::ranges::lower_bound(table[set], value, {}, &Made::value);
    append_steps(table, made.lhs_tiles, made.lhs, steps);
    append_steps(table, set ^ made.lhs_tiles, made.rhs, steps);
    steps.push_back(Step{made.lhs, made.op, made.rhs, value});
}

struct Closest {
    Mask set = 0;
    Value value = 0;
    Value distance = std::numeric_limits<Value>::max();
};

// The closest value to the target, made with as few tiles as possible.
[[nodiscard]] Closest closest_value(const ValueTable& table, std::size_t tile_count, Value target) {
    Closest best;
    const auto consider = [&](Mask set, Value value) {
        const Value distance = value > target ? value - target : target - value;
        if (distance < best.distance) {
            best = Closest{set, value, distance};
        }
    };
    for (int used = 1; std::cmp_less_equal(used, tile_count); ++used) {
        for (Mask set = 1; set < table.size(); ++set) {
            if (std::popcount(set) != used) {
                continue;
            }
            const std::vector<Made>& made = table[set];
            const auto above = std::ranges::lower_bound(made, target, {}, &Made::value);
            if (above != made.begin()) {
                consider(set, std::prev(above)->value);
            }
            if (above != made.end()) {
                consider(set, above->value);
            }
        }
    }
    return best;
}

// --- Every distinct expression -----------------------------------------------

enum class Kind : std::uint8_t { tile, sum, product };

// An expression with its chains flattened: a sum of terms, some subtracted, or a
// product of factors, some divided by. Each operand is an expression's index
// shifted left once, with the low bit set when it is subtracted or divided by.
// A sum's operands are never sums, nor a product's products, so two
// expressions that are "the same solution" have the same kind and operands.
struct Expression {
    Value value{};
    std::array<std::uint32_t, kMaxTiles> operands{};
    std::uint8_t operand_count = 0;
    Kind kind = Kind::tile;
};

struct ExpressionKey {
    std::array<std::uint32_t, kMaxTiles> operands{};
    Kind kind{};

    [[nodiscard]] friend bool operator==(const ExpressionKey&, const ExpressionKey&) = default;
};

struct ExpressionKeyHash {
    [[nodiscard]] std::size_t operator()(const ExpressionKey& key) const noexcept {
        std::uint64_t hash = static_cast<std::uint64_t>(key.kind);
        for (const std::uint32_t operand : key.operands) {
            hash = (hash ^ operand) * 0x100000001B3ULL;
        }
        return static_cast<std::size_t>(hash ^ (hash >> 32U));
    }
};

class Enumerator {
public:
    // `tiles` is sorted. `low` and `high` are the values wanted (they may be
    // equal).
    Enumerator(const std::vector<int>& tiles, Value low, Value high, const std::stop_token& stop)
        : tiles_(tiles),
          low_(low),
          high_(high),
          stop_(stop),
          by_set_(std::size_t{1} << tiles.size()) {}

    // The indices of the expressions that have a wanted value.
    [[nodiscard]] Result<std::vector<std::uint32_t>> run() {
        const auto sets = static_cast<Mask>(by_set_.size());
        for (Mask set = 1; set < sets && !cancelled_; ++set) {
            if (canonical(set) != set) {
                continue;  // the same tile values as an earlier set
            }
            set_ = set;
            // The whole set is never part of anything larger, so only its
            // wanted values need keeping.
            keep_all_ = set != sets - 1;
            if (std::has_single_bit(set)) {
                add_tile(set);
                continue;
            }
            seen_.clear();
            Chain sum{Kind::sum};
            extend(sum, set);
            Chain product{Kind::product};
            product.direct = 1;
            product.inverse = 1;
            extend(product, set);
        }
        if (cancelled_) {
            return std::unexpected(SolveError::cancelled);
        }
        return std::move(wanted_);
    }

    [[nodiscard]] const Expression& expression(std::uint32_t index) const {
        return expressions_[index];
    }

private:
    // A sum or product being put together.
    struct Chain {
        Kind kind;
        std::array<std::uint32_t, kMaxTiles> operands{};
        std::size_t count = 0;
        std::size_t direct_count = 0;
        Value direct = 0;   // total of the terms added, or product of the factors
        Value inverse = 0;  // total subtracted, or product divided by
    };

    // The set holding the same tile values that uses the first of any equal
    // tiles.
    [[nodiscard]] Mask canonical(Mask set) const {
        Mask result = 0;
        std::size_t next = 0;
        for (std::size_t i = 0; i < tiles_.size(); ++i) {
            if (i == 0 || tiles_[i] != tiles_[i - 1]) {
                next = i;
            }
            if ((set & (Mask{1} << i)) != 0) {
                result |= Mask{1} << next;
                ++next;
            }
        }
        return result;
    }

    void add_tile(Mask set) {
        const Value value = tiles_[static_cast<std::size_t>(std::countr_zero(set))];
        keep(Expression{value, {}, 0, Kind::tile});
    }

    void keep(const Expression& expression) {
        const auto index = static_cast<std::uint32_t>(expressions_.size());
        expressions_.push_back(expression);
        by_set_[set_].push_back(index);
        if (expression.value == low_ || expression.value == high_) {
            wanted_.push_back(index);
        }
    }

    // Splits `remaining` into further operands of the chain, every way round.
    // The first part always takes the lowest tile left, so each split is made
    // once.
    void extend(Chain& chain, Mask remaining) {
        const Mask lowest = remaining & (~remaining + 1);
        const Mask others = remaining ^ lowest;
        Mask chosen = others;
        while (true) {
            const Mask part = lowest | chosen;
            // A chain needs two operands, so the first cannot take everything.
            if (chain.count > 0 || part != remaining) {
                for (const std::uint32_t index : by_set_[canonical(part)]) {
                    if (expressions_[index].kind != chain.kind) {
                        with_operand(chain, index, false, remaining ^ part);
                        with_operand(chain, index, true, remaining ^ part);
                    }
                    if (cancelled_) {
                        return;
                    }
                }
            }
            if (chosen == 0) {
                return;
            }
            chosen = (chosen - 1) & others;
        }
    }

    void with_operand(const Chain& chain, std::uint32_t index, bool inverse, Mask remaining) {
        Chain next = chain;
        const Value value = expressions_[index].value;
        Value& side = inverse ? next.inverse : next.direct;
        if (chain.kind == Kind::sum) {
            side += value;
        } else {
            side *= value;
        }
        next.operands[next.count++] = (index << 1U) | (inverse ? 1U : 0U);
        next.direct_count += inverse ? 0U : 1U;
        if (remaining != 0) {
            extend(next, remaining);
        } else {
            finish(next);
        }
    }

    // Keeps the chain if it can be worked in the game: with every term added (or
    // factor multiplied) first, it can whenever the end result is a positive
    // whole number.
    void finish(const Chain& chain) {
        if ((++finished_ % 1024) == 0 && stop_.stop_requested()) {
            cancelled_ = true;
        }
        if (chain.direct_count == 0) {
            return;
        }
        Value value = 0;
        if (chain.kind == Kind::sum) {
            value = chain.direct - chain.inverse;
            if (value <= 0) {
                return;
            }
        } else {
            if (chain.direct % chain.inverse != 0) {
                return;
            }
            value = chain.direct / chain.inverse;
        }
        if (!keep_all_ && value != low_ && value != high_) {
            return;
        }
        ExpressionKey key{chain.operands, chain.kind};
        // The count is at most kMaxTiles; min() tells GCC 16, whose -Warray-bounds
        // would otherwise flag the inlined sort as running past the array.
        std::ranges::sort(std::span(key.operands).first(std::min(chain.count, kMaxTiles)));
        if (!seen_.insert(key).second) {
            return;
        }
        keep(Expression{value, key.operands, static_cast<std::uint8_t>(chain.count), chain.kind});
    }

    const std::vector<int>& tiles_;
    Value low_;
    Value high_;
    const std::stop_token& stop_;

    std::vector<Expression> expressions_;
    std::vector<std::vector<std::uint32_t>> by_set_;
    std::unordered_set<ExpressionKey, ExpressionKeyHash> seen_;  // never iterated
    std::vector<std::uint32_t> wanted_;
    Mask set_ = 0;
    bool keep_all_ = true;
    bool cancelled_ = false;
    std::uint32_t finished_ = 0;
};

// Writes the steps that work an expression out: its operands' own steps, then
// the chain, adding or multiplying before subtracting or dividing, largest
// first.
void write_steps(const Enumerator& enumerator, std::uint32_t index, std::vector<Step>& steps) {
    const Expression& expression = enumerator.expression(index);
    if (expression.kind == Kind::tile) {
        return;
    }
    std::array<std::uint32_t, kMaxTiles> ordered = expression.operands;
    // operand_count is at most kMaxTiles; min() tells GCC 16's -Warray-bounds so.
    const auto operands =
        std::span(ordered).first(std::min<std::size_t>(expression.operand_count, kMaxTiles));
    std::ranges::sort(operands, [&](std::uint32_t a, std::uint32_t b) {
        if ((a & 1U) != (b & 1U)) {
            return (a & 1U) < (b & 1U);
        }
        const Value value_a = enumerator.expression(a >> 1U).value;
        const Value value_b = enumerator.expression(b >> 1U).value;
        return value_a != value_b ? value_a > value_b : a < b;
    });
    for (const std::uint32_t operand : operands) {
        write_steps(enumerator, operand >> 1U, steps);
    }

    const bool sum = expression.kind == Kind::sum;
    Value total = enumerator.expression(operands.front() >> 1U).value;
    for (const std::uint32_t operand : operands.subspan(1)) {
        const Value value = enumerator.expression(operand >> 1U).value;
        const bool inverse = (operand & 1U) != 0;
        Op op = sum ? Op::add : Op::multiply;
        Value result = sum ? total + value : total * value;
        if (inverse) {
            op = sum ? Op::subtract : Op::divide;
            result = sum ? total - value : total / value;
        }
        steps.push_back(Step{total, op, value, result});
        total = result;
    }
}

[[nodiscard]] bool shorter_then_lower(const Solution& a, const Solution& b) {
    if (a.steps().size() != b.steps().size()) {
        return a.steps().size() < b.steps().size();
    }
    if (a.value() != b.value()) {
        return a.value() < b.value();
    }
    return std::ranges::lexicographical_compare(a.steps(), b.steps(),
                                                [](const Step& x, const Step& y) {
                                                    if (x.lhs != y.lhs) {
                                                        return x.lhs > y.lhs;
                                                    }
                                                    if (x.op != y.op) {
                                                        return x.op < y.op;
                                                    }
                                                    return x.rhs > y.rhs;
                                                });
}

[[nodiscard]] bool valid_target(int target) noexcept {
    return target >= kLowestTarget && target <= kHighestTarget;
}

}  // namespace

Result<Solution> best_solution(std::span<const int> tiles, int target,
                               const std::stop_token& stop) {
    return checked_tiles(tiles).and_then([&](const std::vector<int>& sorted) -> Result<Solution> {
        if (!valid_target(target)) {
            return std::unexpected(SolveError::target_out_of_range);
        }
        return value_table(sorted, stop).transform([&](const ValueTable& table) {
            const Closest closest = closest_value(table, sorted.size(), target);
            std::vector<Step> steps;
            append_steps(table, closest.set, closest.value, steps);
            return Solution{std::move(steps), closest.value};
        });
    });
}

Result<Solutions> all_solutions(std::span<const int> tiles, int target, std::size_t limit,
                                const std::stop_token& stop) {
    const Result<std::vector<int>> sorted = checked_tiles(tiles);
    if (!sorted) {
        return std::unexpected(sorted.error());
    }
    if (!valid_target(target)) {
        return std::unexpected(SolveError::target_out_of_range);
    }
    const Result<ValueTable> table = value_table(*sorted, stop);
    if (!table) {
        return std::unexpected(table.error());
    }
    const Value distance = closest_value(*table, sorted->size(), target).distance;

    Enumerator enumerator(*sorted, target - distance, target + distance, stop);
    const auto found = enumerator.run();
    if (!found) {
        return std::unexpected(found.error());
    }

    Solutions result;
    result.distance = distance;
    result.total = found->size();
    result.solutions.reserve(found->size());
    for (const std::uint32_t index : *found) {
        if (stop.stop_requested()) {
            return std::unexpected(SolveError::cancelled);
        }
        std::vector<Step> steps;
        write_steps(enumerator, index, steps);
        result.solutions.emplace_back(std::move(steps), enumerator.expression(index).value);
    }
    // Stable: expressions that print the same steps keep the order they were
    // found in, which is itself fixed.
    std::ranges::stable_sort(result.solutions, shorter_then_lower);
    if (result.solutions.size() > limit) {
        result.solutions.erase(result.solutions.begin() + static_cast<std::ptrdiff_t>(limit),
                               result.solutions.end());
    }
    return result;
}

Result<FewestSteps> fewest_steps(std::span<const int> tiles, const std::stop_token& stop) {
    return checked_tiles(tiles)
        .and_then([&](const std::vector<int>& sorted) { return value_table(sorted, stop); })
        .transform([](const ValueTable& table) {
            FewestSteps fewest{};
            for (Mask set = 1; set < table.size(); ++set) {
                const int steps = std::popcount(set) - 1;
                for (const Made& made : table[set]) {
                    if (made.value < kLowestGeneratedTarget || made.value > kHighestTarget) {
                        continue;
                    }
                    auto& entry =
                        fewest[static_cast<std::size_t>(made.value - kLowestGeneratedTarget)];
                    if (!entry || steps < *entry) {
                        entry = steps;
                    }
                }
            }
            return fewest;
        });
}

}  // namespace countdown::numbers
