// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later

// One benchmark for each timed row of the performance budgets
// (docs/product/engine-requirements.md, E12), with inputs chosen as the worst of
// a few thousand tried. Run from a Release build; see docs/testing.md.

#include <countdown/countdown.hpp>

#include <catch2/benchmark/catch_benchmark.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <chrono>
#include <stop_token>
#include <thread>
#include <vector>

using namespace countdown;
using countdown::letters::Dictionary;

namespace {

// Divisible into each other many ways, so these make the most distinct values.
constexpr std::array<int, 6> kHardTiles{96, 48, 24, 12, 6, 3};
constexpr int kMostSolutionsTarget = 100;
constexpr int kSlowestTarget = 600;
// Large, nearly equal tiles that cannot reach the target.
constexpr std::array<int, 6> kUnreachableTiles{100, 99, 98, 97, 96, 95};
constexpr int kUnreachableTarget = 997;

// Nine common letters, which make about as many words as any rack.
constexpr const char* kRichRack = "aeinrstle";

const Dictionary& english() {
    static const Dictionary dictionary = *Dictionary::load_from_file(COUNTDOWN_DICTIONARY_PATH);
    return dictionary;
}

}  // namespace

TEST_CASE("budget: load the dictionary", "[budget]") {
    BENCHMARK("load_from_file") {
        return Dictionary::load_from_file(COUNTDOWN_DICTIONARY_PATH);
    };
}

TEST_CASE("budget: check an answer", "[budget]") {
    const Dictionary& dictionary = english();
    BENCHMARK("check_word") {
        return letters::check_word(dictionary, kRichRack, "entrails", 3);
    };

    const auto solution = numbers::all_solutions(kHardTiles, kMostSolutionsTarget);
    REQUIRE(solution.has_value());
    const auto moves = numbers::moves_of(solution->solutions.back());
    BENCHMARK("check_answer (numbers)") {
        return numbers::check_answer(kHardTiles, moves, solution->solutions.back().value());
    };
}

TEST_CASE("budget: all words in a rack", "[budget]") {
    const Dictionary& dictionary = english();
    BENCHMARK("find_matches") {
        return dictionary.find_matches(kRichRack, 1);
    };
}

TEST_CASE("budget: best numbers solution", "[budget]") {
    BENCHMARK("best_solution (slowest reachable)") {
        return numbers::best_solution(kHardTiles, kSlowestTarget);
    };
    BENCHMARK("best_solution (unreachable)") {
        return numbers::best_solution(kUnreachableTiles, kUnreachableTarget);
    };
}

TEST_CASE("budget: all solutions", "[budget]") {
    BENCHMARK("all_solutions (most solutions)") {
        return numbers::all_solutions(kHardTiles, kMostSolutionsTarget);
    };
    BENCHMARK("all_solutions (unreachable)") {
        return numbers::all_solutions(kUnreachableTiles, kUnreachableTarget);
    };
}

TEST_CASE("budget: generate one round", "[budget]") {
    const Dictionary& dictionary = english();
    BENCHMARK("generate_letters (hard)") {
        Random random{113};
        return generate_letters(dictionary, random, Difficulty::hard);
    };
    BENCHMARK("generate_numbers (hard)") {
        Random random{278};
        return generate_numbers(random, std::nullopt, Difficulty::hard);
    };
    BENCHMARK("generate_conundrum") {
        Random random{1};
        return generate_conundrum(dictionary, random, Difficulty::hard);
    };
}

TEST_CASE("budget: generate a Daily set", "[budget]") {
    const Dictionary& dictionary = english();
    BENCHMARK("daily::make_set") {
        return daily::make_set(std::chrono::year{2027} / 1 / 1, "en", dictionary);
    };
}

// Not a BENCHMARK: what is timed is from asking to stop until the work returns.
TEST_CASE("budget: stop after cancellation is requested", "[budget]") {
    using Clock = std::chrono::steady_clock;
    Clock::duration worst{};
    for (int delay_ms = 0; delay_ms <= 16; delay_ms += 2) {
        std::stop_source source;
        Clock::time_point returned;
        std::thread worker([&] {
            static_cast<void>(numbers::all_solutions(kHardTiles, kMostSolutionsTarget,
                                                     numbers::kAllSolutions, source.get_token()));
            returned = Clock::now();
        });
        std::this_thread::sleep_for(std::chrono::milliseconds(delay_ms));
        const Clock::time_point asked = Clock::now();
        source.request_stop();
        worker.join();
        // The work may have finished before it was asked.
        if (returned > asked) {
            worst = std::max(worst, returned - asked);
        }
    }
    const auto worst_us = std::chrono::duration_cast<std::chrono::microseconds>(worst).count();
    WARN("worst time to stop: " << worst_us << " microseconds");
    // A fifth of the phone budget of 50 ms.
    CHECK(worst < std::chrono::milliseconds(10));
}
