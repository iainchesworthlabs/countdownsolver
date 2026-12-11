// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later

// The Daily set against the bundled English word list, pinned by a golden file.

#include <countdown/daily.hpp>
#include <countdown/difficulty.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/numbers/search.hpp>

#include <catch2/catch_test_macros.hpp>

#include <algorithm>
#include <array>
#include <chrono>
#include <cstdint>
#include <format>
#include <fstream>
#include <stop_token>
#include <string>
#include <vector>

using namespace countdown;
using countdown::letters::Dictionary;
using std::chrono::year_month_day;
using namespace std::chrono_literals;

namespace {

const Dictionary& english() {
    static const Dictionary dictionary = *Dictionary::load_from_file(COUNTDOWN_DICTIONARY_PATH);
    return dictionary;
}

[[nodiscard]] Dictionary tiny() {
    return Dictionary::from_words({"a"});
}

// The first days, month and year ends, both kinds of February, and some far off.
const std::vector<year_month_day> kGoldenDates{
    2027y / 1 / 1,   2027y / 1 / 2,  2027y / 1 / 3,   2027y / 1 / 4,   2027y / 1 / 5,
    2027y / 1 / 6,   2027y / 1 / 7,  2027y / 1 / 8,   2027y / 1 / 31,  2027y / 2 / 1,
    2027y / 2 / 28,  2027y / 3 / 1,  2027y / 3 / 28,  2027y / 4 / 30,  2027y / 6 / 15,
    2027y / 7 / 4,   2027y / 9 / 9,  2027y / 10 / 31, 2027y / 11 / 30, 2027y / 12 / 31,
    2028y / 1 / 1,   2028y / 2 / 28, 2028y / 2 / 29,  2028y / 3 / 1,   2028y / 7 / 20,
    2028y / 12 / 31, 2029y / 1 / 1,  2030y / 5 / 5,   2032y / 2 / 29,  2038y / 1 / 19,
    2099y / 12 / 31, 2100y / 2 / 28, 2100y / 3 / 1,
};

// FNV-1a of every word, one per line, so that line endings in a checkout do not
// matter.
[[nodiscard]] std::uint64_t checksum(const Dictionary& dictionary) {
    std::uint64_t value = 0xCBF29CE484222325ULL;
    const auto add = [&value](char c) {
        value ^= static_cast<unsigned char>(c);
        value *= 0x100000001B3ULL;
    };
    for (const std::string& word : dictionary.sample(1, dictionary.size())) {
        for (const char c : word) {
            add(c);
        }
        add('\n');
    }
    return value;
}

[[nodiscard]] std::string describe(const NumbersRound& round) {
    std::string text;
    for (const int tile : round.tiles) {
        text += std::format("{}{}", text.empty() ? "" : ",", tile);
    }
    return text + std::format("={}", round.target);
}

[[nodiscard]] std::string describe(const daily::Set& set) {
    return std::format("{:04}-{:02}-{:02} #{} {} {} {} {} {}:{}", static_cast<int>(set.date.year()),
                       static_cast<unsigned>(set.date.month()),
                       static_cast<unsigned>(set.date.day()), set.number, set.first_letters.rack,
                       describe(set.first_numbers), set.second_letters.rack,
                       describe(set.second_numbers), set.conundrum.scramble, set.conundrum.answer);
}

[[nodiscard]] std::vector<std::string> lines_of(const std::string& path) {
    std::ifstream input(path);
    std::vector<std::string> lines;
    for (std::string line; std::getline(input, line);) {
        if (!line.empty() && line.back() == '\r') {
            line.pop_back();
        }
        if (!line.empty() && line.front() != '#') {
            lines.push_back(line);
        }
    }
    return lines;
}

}  // namespace

TEST_CASE("the Daily sets match the golden file", "[daily][golden]") {
    std::vector<std::string> actual{
        std::format("generator-version {}", daily::kGeneratorVersion),
        std::format("word-list-checksum {:016x}", checksum(english())),
    };
    for (const year_month_day date : kGoldenDates) {
        const auto set = daily::make_set(date, "en", english());
        REQUIRE(set.has_value());
        actual.push_back(describe(*set));
    }

    const std::vector<std::string> expected = lines_of(COUNTDOWN_TEST_DATA_DIR "/daily_golden.txt");
    if (actual != expected) {
        // Left in the test's working directory, to copy over the golden file once
        // the generator version has been raised.
        std::ofstream output("daily_golden.actual.txt");
        output << "# The Daily sets of one generator version. See docs/testing.md.\n";
        for (const std::string& line : actual) {
            output << line << '\n';
        }
    }
    INFO(
        "If the sets, the word list or the generator changed on purpose, raise "
        "daily::kGeneratorVersion and replace tests/data/daily_golden.txt with the "
        "daily_golden.actual.txt this test wrote.");
    REQUIRE(expected.size() == actual.size());
    for (std::size_t i = 0; i < actual.size(); ++i) {
        CHECK(actual[i] == expected[i]);
    }
}

// One test case for what needs the whole English list: loading it takes a while
// in a sanitised build, and CTest runs each case in a process of its own.
TEST_CASE("an English Daily set is Normal throughout, and shares its numbers with every language",
          "[daily]") {
    CHECK(daily::large_enough(english()));

    const auto set = daily::make_set(2027y / 5 / 17, "en", english());
    REQUIRE(set.has_value());
    CHECK(set->language == "en");
    CHECK(set->date == 2027y / 5 / 17);
    CHECK(set->generator_version == daily::kGeneratorVersion);
    for (const LettersRound* round : {&set->first_letters, &set->second_letters}) {
        CHECK(round->difficulty == Difficulty::normal);
        CHECK(rate_letters(english(), round->rack).difficulty == Difficulty::normal);
    }
    for (const NumbersRound* round : {&set->first_numbers, &set->second_numbers}) {
        CHECK(round->difficulty == Difficulty::normal);
        CHECK(round->fewest_steps == 4);
    }
    const auto large = [](const NumbersRound& round) {
        return std::ranges::count_if(round.tiles, [](int tile) { return tile > 10; });
    };
    CHECK(large(set->first_numbers) == 1);
    CHECK(large(set->second_numbers) == 2);
    CHECK(set->conundrum.difficulty == Difficulty::normal);
    CHECK(set->first_letters.rack != set->second_letters.rack);

    // Any large list will do to show that the language changes the letters.
    const auto other = daily::make_set(2027y / 5 / 17, "xx", english());
    REQUIRE(other.has_value());
    CHECK(set->first_numbers == other->first_numbers);
    CHECK(set->second_numbers == other->second_numbers);
    CHECK(set->first_letters.rack != other->first_letters.rack);
    CHECK(set->second_letters.rack != other->second_letters.rack);
    CHECK(set->conundrum.scramble != other->conundrum.scramble);
}

TEST_CASE("sets are numbered by date from the first", "[daily]") {
    CHECK(daily::set_number(daily::kFirstDate) == 1);
    CHECK(daily::set_number(2027y / 1 / 2) == 2);
    CHECK(daily::set_number(2027y / 12 / 31) == 365);
    CHECK(daily::set_number(2028y / 1 / 1) == 366);
    CHECK(daily::set_number(2028y / 2 / 29) == 425);
    CHECK(daily::set_number(2028y / 3 / 1) == 426);
    CHECK(daily::set_number(2029y / 1 / 1) == 732);
}

TEST_CASE("a date before the first, or that does not exist, is refused", "[daily]") {
    CHECK(daily::set_number(2026y / 12 / 31).error() == SolveError::date_out_of_range);
    CHECK(daily::set_number(2027y / 2 / 29).error() == SolveError::date_out_of_range);
    CHECK(daily::make_set(2026y / 12 / 31, "en", tiny()).error() == SolveError::date_out_of_range);
}

TEST_CASE("an unknown generator version is refused", "[daily]") {
    CHECK(daily::make_set(2027y / 1 / 1, "en", tiny(), daily::kGeneratorVersion + 1).error() ==
          SolveError::unsupported_version);
}

TEST_CASE("a Daily set reports a list that cannot make one", "[daily]") {
    CHECK_FALSE(daily::large_enough(tiny()));
    CHECK(daily::make_set(2027y / 1 / 1, "en", tiny()).error() == SolveError::no_solution);
}

TEST_CASE("making a set can be cancelled", "[daily]") {
    std::stop_source source;
    source.request_stop();
    CHECK(daily::make_set(2027y / 1 / 1, "en", tiny(), daily::kGeneratorVersion, source.get_token())
              .error() == SolveError::cancelled);
}

TEST_CASE("the round seed is the FNV-1a hash of the round's name", "[daily]") {
    // Computed independently: fnv1a64("daily/1/2027-01-01/en/1") and
    // fnv1a64("daily/1/2028-02-29/-/4").
    CHECK(daily::round_seed(1, 2027y / 1 / 1, "en", 1) == 0xBEF2673E780EB314ULL);
    CHECK(daily::round_seed(1, 2028y / 2 / 29, "-", 4) == 0x06DB09BBAEA83339ULL);
}
