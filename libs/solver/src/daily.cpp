// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/daily.hpp>

#include <countdown/random.hpp>

#include <format>

namespace countdown::daily {
namespace {

// 64-bit FNV-1a.
[[nodiscard]] std::uint64_t hash(std::string_view text) noexcept {
    std::uint64_t value = 0xCBF29CE484222325ULL;
    for (const char c : text) {
        value ^= static_cast<unsigned char>(c);
        value *= 0x100000001B3ULL;
    }
    return value;
}

constexpr std::string_view kAnyLanguage = "-";

}  // namespace

Result<int> set_number(std::chrono::year_month_day date) {
    using std::chrono::sys_days;
    if (!date.ok() || date < kFirstDate) {
        return std::unexpected(SolveError::date_out_of_range);
    }
    return static_cast<int>((sys_days{date} - sys_days{kFirstDate}).count()) + 1;
}

bool large_enough(const letters::Dictionary& dictionary) {
    return dictionary.size() >= kMinimumWords &&
           dictionary.words_of_length(dictionary.alphabet().rack_size).size() >=
               kMinimumRackLengthWords;
}

std::uint64_t round_seed(int version, std::chrono::year_month_day date, std::string_view language,
                         int round) {
    return hash(std::format("daily/{}/{:04}-{:02}-{:02}/{}/{}", version,
                            static_cast<int>(date.year()), static_cast<unsigned>(date.month()),
                            static_cast<unsigned>(date.day()), language, round));
}

Result<Set> make_set(std::chrono::year_month_day date, std::string_view language,
                     const letters::Dictionary& dictionary, int version,
                     const std::stop_token& stop) {
    if (version != kGeneratorVersion) {
        return std::unexpected(SolveError::unsupported_version);
    }
    const Result<int> number = set_number(date);
    if (!number) {
        return std::unexpected(number.error());
    }

    const auto random_for = [&](std::string_view seed_language, int round) {
        return Random{round_seed(version, date, seed_language, round)};
    };
    const auto letters_round = [&](int round) {
        Random random = random_for(language, round);
        return generate_letters(dictionary, random, Difficulty::normal, stop);
    };
    const auto numbers_round = [&](int round, int large_count) {
        Random random = random_for(kAnyLanguage, round);
        return generate_numbers(random, large_count, Difficulty::normal, stop);
    };

    const auto first_letters = letters_round(1);
    if (!first_letters) {
        return std::unexpected(first_letters.error());
    }
    const auto first_numbers = numbers_round(2, 1);
    if (!first_numbers) {
        return std::unexpected(first_numbers.error());
    }
    const auto second_letters = letters_round(3);
    if (!second_letters) {
        return std::unexpected(second_letters.error());
    }
    const auto second_numbers = numbers_round(4, 2);
    if (!second_numbers) {
        return std::unexpected(second_numbers.error());
    }
    Random random = random_for(language, 5);
    const auto conundrum = generate_conundrum(dictionary, random, Difficulty::normal, stop);
    if (!conundrum) {
        return std::unexpected(conundrum.error());
    }

    return Set{*number,        date,           std::string(language), version,
               *first_letters, *first_numbers, *second_letters,       *second_numbers,
               *conundrum};
}

}  // namespace countdown::daily
