// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/random.hpp>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <cstdint>
#include <numeric>
#include <vector>

using countdown::Random;

// Every vector here was computed independently of the C++ implementation. They
// pin the output on every compiler and platform: the Daily set depends on it.

TEST_CASE("Random is SplitMix64", "[random]") {
    Random from_zero{0};
    CHECK(from_zero.next() == 0xE220A8397B1DCDAFULL);
    CHECK(from_zero.next() == 0x6E789E6AA1B965F4ULL);
    CHECK(from_zero.next() == 0x06C45D188009454FULL);
    CHECK(from_zero.next() == 0xF88BB8A8724C81ECULL);

    Random seeded{12345};
    CHECK(seeded.next() == 0x22118258A9D111A0ULL);
    CHECK(seeded.next() == 0x346EDCE5F713F8EDULL);
    CHECK(seeded.next() == 0x1E9A57BC80E6721DULL);
}

TEST_CASE("Random::below follows the fixed rejection rule", "[random]") {
    SECTION("small bound") {
        Random random{42};
        for (const std::uint64_t expected : {1U, 1U, 0U, 0U, 4U, 0U, 1U, 2U, 1U, 2U}) {
            CHECK(random.below(6) == expected);
        }
    }
    SECTION("large bound") {
        Random random{42};
        for (const std::uint64_t expected :
             {999073361ULL, 478109794ULL, 487777874ULL, 813869659ULL, 231233783ULL}) {
            CHECK(random.below(1000000007ULL) == expected);
        }
    }
    SECTION("a bound just over half the range, where draws are often rejected") {
        Random random{7};
        for (const std::uint64_t expected :
             {7392729709960833537ULL, 1529793891446696394ULL, 8483179396677329707ULL,
              7711100304988943181ULL, 6849861940886463535ULL}) {
            CHECK(random.below((1ULL << 63U) + 1) == expected);
        }
    }
}

TEST_CASE("Random::below(1) is always 0", "[random]") {
    Random random{99};
    for (int i = 0; i < 100; ++i) {
        CHECK(random.below(1) == 0);
    }
}

TEST_CASE("Random::below(0) returns 0 without drawing", "[random]") {
    Random random{0};
    CHECK(random.below(0) == 0);
    CHECK(random.next() == 0xE220A8397B1DCDAFULL);
}

TEST_CASE("Random::below is close to uniform", "[random]") {
    Random random{2026};
    std::array<int, 6> counts{};
    constexpr int draws = 100000;
    for (int i = 0; i < draws; ++i) {
        ++counts.at(static_cast<std::size_t>(random.below(6)));
    }
    constexpr int expected = draws / 6;
    for (const int count : counts) {
        CHECK(count > expected - expected / 20);
        CHECK(count < expected + expected / 20);
    }
}

TEST_CASE("Random::shuffle gives fixed permutations", "[random]") {
    SECTION("ten items") {
        std::vector<int> items(10);
        std::iota(items.begin(), items.end(), 0);
        Random{1}.shuffle(items);
        CHECK(items == std::vector<int>{4, 2, 8, 1, 9, 3, 0, 6, 7, 5});
    }
    SECTION("twenty-six items") {
        std::vector<int> items(26);
        std::iota(items.begin(), items.end(), 0);
        Random{0xDEADBEEF}.shuffle(items);
        CHECK(items == std::vector<int>{8,  0,  3, 17, 2,  21, 23, 12, 13, 25, 10, 6, 1,
                                        15, 16, 9, 24, 11, 18, 7,  22, 20, 14, 5,  4, 19});
    }
}

TEST_CASE("Random::shuffle leaves empty and single-item ranges alone", "[random]") {
    Random random{0};
    std::vector<int> empty;
    random.shuffle(empty);
    CHECK(empty.empty());

    std::vector<int> one{5};
    random.shuffle(one);
    CHECK(one == std::vector<int>{5});

    // Neither drew anything.
    CHECK(random.next() == 0xE220A8397B1DCDAFULL);
}
