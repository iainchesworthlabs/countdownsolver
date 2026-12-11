// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/numbers/check.hpp>
#include <countdown/numbers/numbers_game.hpp>
#include <countdown/numbers/search.hpp>
#include <countdown/random.hpp>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <cstddef>
#include <map>
#include <stop_token>
#include <string>
#include <vector>

using namespace countdown::numbers;
using countdown::Random;
using countdown::SolveError;

namespace {

// --- An independent, naive enumeration to compare against ---------------------
// Works every order of steps, writes each expression out with its chains
// flattened and sorted, and so counts the distinct ones.

struct Naive {
    Value value{};
    char kind = 't';
    std::vector<std::string> direct;
    std::vector<std::string> inverse;
    std::string text;
};

struct Found {
    Value value{};
    std::size_t fewest_steps = 0;
};

[[nodiscard]] Naive join(const Naive& a, const Naive& b, Op op, Value value) {
    Naive result;
    result.value = value;
    result.kind = (op == Op::add || op == Op::subtract) ? 's' : 'p';
    const bool inverted = op == Op::subtract || op == Op::divide;
    const auto add = [&result](const Naive& part, bool flip) {
        auto& same = flip ? result.inverse : result.direct;
        auto& other = flip ? result.direct : result.inverse;
        if (part.kind == result.kind) {
            same.insert(same.end(), part.direct.begin(), part.direct.end());
            other.insert(other.end(), part.inverse.begin(), part.inverse.end());
        } else {
            same.push_back(part.text);
        }
    };
    add(a, false);
    add(b, inverted);
    std::ranges::sort(result.direct);
    std::ranges::sort(result.inverse);
    result.text = std::string(1, result.kind) + "(";
    for (const auto& part : result.direct) {
        result.text += part + ",";
    }
    result.text += "|";
    for (const auto& part : result.inverse) {
        result.text += part + ",";
    }
    result.text += ")";
    return result;
}

void explore(std::vector<std::pair<Naive, std::size_t>>& items,
             std::map<std::string, Found>& found) {
    for (std::size_t i = 0; i < items.size(); ++i) {
        for (std::size_t j = 0; j < items.size(); ++j) {
            if (i == j) {
                continue;
            }
            for (const Op op : {Op::add, Op::subtract, Op::multiply, Op::divide}) {
                const auto value = apply(op, items[i].first.value, items[j].first.value);
                if (!value) {
                    continue;
                }
                const Naive made = join(items[i].first, items[j].first, op, *value);
                const std::size_t steps = items[i].second + items[j].second + 1;
                found.try_emplace(made.text, Found{made.value, steps});
                std::vector<std::pair<Naive, std::size_t>> next{{made, steps}};
                for (std::size_t k = 0; k < items.size(); ++k) {
                    if (k != i && k != j) {
                        next.push_back(items[k]);
                    }
                }
                explore(next, found);
            }
        }
    }
}

struct Expected {
    Value distance{};
    std::size_t total = 0;
    std::size_t fewest_steps = 0;
};

[[nodiscard]] Expected naive_search(const std::vector<int>& tiles, int target) {
    std::vector<std::pair<Naive, std::size_t>> items;
    std::map<std::string, Found> found;
    for (const int tile : tiles) {
        const std::string text = std::to_string(tile);
        items.push_back({Naive{tile, 't', {}, {}, text}, 0});
        found.try_emplace(text, Found{tile, 0});
    }
    explore(items, found);

    Expected expected{.distance = 1000000};
    for (const auto& [text, entry] : found) {
        const Value distance = entry.value > target ? entry.value - target : target - entry.value;
        if (distance < expected.distance) {
            expected = Expected{distance, 0, entry.fewest_steps};
        }
        if (distance == expected.distance) {
            ++expected.total;
            expected.fewest_steps = std::min(expected.fewest_steps, entry.fewest_steps);
        }
    }
    return expected;
}

// ------------------------------------------------------------------------------

[[nodiscard]] std::vector<std::string> described(const Solutions& solutions) {
    std::vector<std::string> out;
    for (const Solution& solution : solutions.solutions) {
        out.push_back(solution.describe());
    }
    return out;
}

[[nodiscard]] std::vector<int> deal(Random& random, std::size_t count) {
    std::vector<int> pool{25, 50, 75, 100};
    for (int n = 1; n <= 10; ++n) {
        pool.push_back(n);
        pool.push_back(n);
    }
    random.shuffle(pool);
    pool.resize(count);
    return pool;
}

void check_every_solution(const std::vector<int>& tiles, int target, const Solutions& result) {
    std::size_t previous_steps = 0;
    for (const Solution& solution : result.solutions) {
        INFO(solution.describe());
        const auto checked = check_answer(tiles, moves_of(solution), solution.value());
        REQUIRE(checked.has_value());
        const Value distance =
            solution.value() > target ? solution.value() - target : target - solution.value();
        REQUIRE(distance == result.distance);
        REQUIRE(solution.steps().size() >= previous_steps);
        previous_steps = solution.steps().size();
        // Each recorded result is the arithmetic of its step.
        for (const Step& step : solution.steps()) {
            REQUIRE(apply(step.op, step.lhs, step.rhs) == step.result);
        }
    }
}

}  // namespace

TEST_CASE("hand-counted sets match exactly, duplicate tiles included", "[search][numbers]") {
    SECTION("two equal tiles are one tile twice, not two solutions") {
        // 50 x 2 x 2, and 50 x (2 + 2).
        const std::vector<int> tiles{50, 2, 2};
        const auto result = all_solutions(tiles, 200);
        REQUIRE(result.has_value());
        CHECK(result->distance == 0);
        CHECK(result->total == 2);
        REQUIRE(result->solutions.size() == 2);
        check_every_solution(tiles, 200, *result);
    }
    SECTION("steps that cancel out still make a different solution") {
        // 100 x 2, and four ways of also using up the two 3s: 100 x 2 x 3 / 3;
        // 100 x 2 + 3 - 3; (100 + 3 - 3) x 2; and 100 x (2 + 3 - 3).
        const std::vector<int> tiles{100, 2, 3, 3};
        const auto result = all_solutions(tiles, 200);
        REQUIRE(result.has_value());
        CHECK(result->total == 5);
        REQUIRE(result->solutions.size() == 5);
        CHECK(result->solutions[0].steps().size() == 1);
        CHECK(result->solutions[1].steps().size() == 3);
        check_every_solution(tiles, 200, *result);
    }
}

TEST_CASE("the same sum worked in another order is one solution", "[search][numbers]") {
    const std::vector<int> tiles{100, 5, 3};
    const auto result = all_solutions(tiles, 102);
    REQUIRE(result.has_value());
    CHECK(result->total == 1);
    CHECK(result->distance == 0);
}

TEST_CASE("a tile that is the target is a solution with no steps", "[search][numbers]") {
    const std::vector<int> tiles{100, 100};
    const auto result = all_solutions(tiles, 100);
    REQUIRE(result.has_value());
    CHECK(result->total == 1);
    REQUIRE(result->solutions.size() == 1);
    CHECK(result->solutions[0].steps().empty());
    CHECK(result->solutions[0].value() == 100);
}

TEST_CASE("an unreachable target gives every way to the closest values", "[search][numbers]") {
    SECTION("only from below") {
        const auto result = all_solutions(std::vector<int>{1, 1}, 100);
        REQUIRE(result.has_value());
        CHECK(result->distance == 98);
        CHECK(result->total == 1);
        CHECK(result->solutions.front().value() == 2);
    }
    SECTION("one above and one below") {
        const std::vector<int> tiles{100, 2};
        const auto result = all_solutions(tiles, 101);
        REQUIRE(result.has_value());
        CHECK(result->distance == 1);
        REQUIRE(result->total == 2);
        CHECK(result->solutions[0].value() == 100);  // no steps, so first
        CHECK(result->solutions[1].value() == 102);
        check_every_solution(tiles, 101, *result);
    }
}

TEST_CASE("counts and shortest solutions match a naive enumeration", "[search][numbers]") {
    Random random{20261211};
    for (int round = 0; round < 24; ++round) {
        const std::vector<int> tiles = deal(random, 4);
        const int target = 100 + static_cast<int>(random.below(round % 2 == 0 ? 80 : 900));
        CAPTURE(tiles, target);
        const Expected expected = naive_search(tiles, target);

        const auto all = all_solutions(tiles, target);
        REQUIRE(all.has_value());
        CHECK(all->distance == expected.distance);
        CHECK(all->total == expected.total);
        CHECK(all->solutions.size() == expected.total);
        CHECK(all->solutions.front().steps().size() == expected.fewest_steps);
        check_every_solution(tiles, target, *all);

        const auto best = best_solution(tiles, target);
        REQUIRE(best.has_value());
        CHECK(best->steps().size() == expected.fewest_steps);
        CHECK(check_answer(tiles, moves_of(*best), best->value()).has_value());
    }
}

TEST_CASE("five tiles with repeats match a naive enumeration", "[search][numbers]") {
    const std::vector<int> tiles{2, 2, 3, 3, 50};
    const Expected expected = naive_search(tiles, 103);
    const auto all = all_solutions(tiles, 103);
    REQUIRE(all.has_value());
    CHECK(all->distance == expected.distance);
    CHECK(all->total == expected.total);
}

TEST_CASE("every six-tile solution is legal", "[search][numbers]") {
    Random random{6};
    for (int round = 0; round < 5; ++round) {
        const std::vector<int> tiles = deal(random, 6);
        const int target = 101 + static_cast<int>(random.below(899));
        CAPTURE(tiles, target);
        const auto all = all_solutions(tiles, target);
        REQUIRE(all.has_value());
        check_every_solution(tiles, target, *all);

        auto texts = described(*all);
        CHECK(texts.size() == all->total);
    }
}

TEST_CASE("the closest value agrees with the existing solver", "[search][numbers]") {
    // Five tiles: the existing solver tries every order of steps, which is slow
    // with six in a sanitised build.
    Random random{11};
    for (int round = 0; round < 8; ++round) {
        const std::vector<int> tiles = deal(random, 5);
        const int target = 101 + static_cast<int>(random.below(899));
        CAPTURE(tiles, target);
        const auto old = NumbersGame{}.with_target(target).with_numbers(tiles).solve({true});
        const auto best = best_solution(tiles, target);
        REQUIRE(old.has_value());
        REQUIRE(best.has_value());
        const auto distance = [target](Value v) { return v > target ? v - target : target - v; };
        CHECK(distance(best->value()) == distance(old->solution.value()));
    }
}

TEST_CASE("the order of the tiles does not change the result", "[search][numbers]") {
    const auto first = all_solutions(std::vector<int>{75, 50, 2, 3, 8, 7}, 812);
    const auto second = all_solutions(std::vector<int>{7, 2, 75, 8, 3, 50}, 812);
    REQUIRE(first.has_value());
    REQUIRE(second.has_value());
    CHECK(first->total == second->total);
    CHECK(described(*first) == described(*second));
}

TEST_CASE("the first solution is pinned", "[search][numbers]") {
    // Fixed so that a platform that orders solutions differently fails here.
    const auto result = all_solutions(std::vector<int>{100, 25, 6, 3, 2, 1}, 625, 3);
    REQUIRE(result.has_value());
    REQUIRE(result->solutions.size() == 3);
    CHECK(result->solutions[0].describe() == "1. 100 x 6 = 600\n2. 600 + 25 = 625\n");
}

TEST_CASE("a limit shortens the list but not the count", "[search][numbers]") {
    const std::vector<int> tiles{75, 50, 2, 3, 8, 7};
    const auto all = all_solutions(tiles, 812);
    REQUIRE(all.has_value());
    REQUIRE(all->total > 2);
    const auto two = all_solutions(tiles, 812, 2);
    REQUIRE(two.has_value());
    CHECK(two->total == all->total);
    REQUIRE(two->solutions.size() == 2);
    CHECK(two->solutions[0] == all->solutions[0]);
    CHECK(two->solutions[1] == all->solutions[1]);
    const auto none = all_solutions(tiles, 812, 0);
    REQUIRE(none.has_value());
    CHECK(none->solutions.empty());
    CHECK(none->total == all->total);
}

TEST_CASE("fewest_steps agrees with the shortest solution", "[search][numbers]") {
    const std::vector<int> tiles{50, 8, 4, 4, 2, 1};
    const auto table = fewest_steps(tiles);
    REQUIRE(table.has_value());
    for (int target = kLowestGeneratedTarget; target <= kHighestTarget; target += 37) {
        CAPTURE(target);
        const auto best = best_solution(tiles, target);
        REQUIRE(best.has_value());
        const auto& entry = (*table)[static_cast<std::size_t>(target - kLowestGeneratedTarget)];
        if (best->value() == target) {
            REQUIRE(entry.has_value());
            CHECK(static_cast<std::size_t>(*entry) == best->steps().size());
        } else {
            CHECK_FALSE(entry.has_value());
        }
    }
}

TEST_CASE("the search refuses malformed rounds", "[search][numbers]") {
    const std::vector<int> good{1, 2, 3};
    CHECK(best_solution(std::vector<int>{}, 500).error() == SolveError::empty_input);
    CHECK(best_solution(std::vector<int>{1, 2, 3, 4, 5, 6, 7}, 500).error() ==
          SolveError::count_out_of_range);
    CHECK(best_solution(std::vector<int>{0, 2}, 500).error() == SolveError::number_out_of_range);
    CHECK(best_solution(std::vector<int>{101}, 500).error() == SolveError::number_out_of_range);
    CHECK(best_solution(good, 99).error() == SolveError::target_out_of_range);
    CHECK(all_solutions(good, 1000).error() == SolveError::target_out_of_range);
    CHECK(all_solutions(std::vector<int>{}, 500).error() == SolveError::empty_input);
    CHECK(fewest_steps(std::vector<int>{}).error() == SolveError::empty_input);
}

TEST_CASE("a search asked to stop reports that it was cancelled", "[search][numbers]") {
    std::stop_source source;
    source.request_stop();
    const std::vector<int> tiles{75, 50, 2, 3, 8, 7};
    CHECK(best_solution(tiles, 812, source.get_token()).error() == SolveError::cancelled);
    CHECK(all_solutions(tiles, 812, kAllSolutions, source.get_token()).error() ==
          SolveError::cancelled);
    CHECK(fewest_steps(tiles, source.get_token()).error() == SolveError::cancelled);
}
