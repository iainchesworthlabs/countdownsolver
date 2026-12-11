// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/error.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/rounds.hpp>

#include <chrono>
#include <cstdint>
#include <stop_token>
#include <string>
#include <string_view>

// The Daily set: five rounds that depend only on the date, the language and the
// generator version, so that everyone playing a date in a language gets the same
// ones with no server.
//
// The date is the player's local calendar date: the new set arrives at their own
// midnight. The library reads no clock; the caller passes that date in.

namespace countdown::daily {

// Raised when anything that changes a set changes: the generators, the
// difficulty thresholds or a bundled word list.
inline constexpr int kGeneratorVersion = 1;

// Set #1. To be the day 1.0 is released; until that is known this is a
// placeholder.
inline constexpr std::chrono::year_month_day kFirstDate{std::chrono::year{2027},
                                                        std::chrono::January, std::chrono::day{1}};

// The smallest word list that can have its own letters and conundrum rounds.
inline constexpr std::size_t kMinimumWords = 20000;
inline constexpr std::size_t kMinimumRackLengthWords = 2000;

struct Set {
    int number = 0;
    std::chrono::year_month_day date;
    std::string language;
    int generator_version = kGeneratorVersion;
    // In the order they are played.
    LettersRound first_letters;
    NumbersRound first_numbers;  // one large tile
    LettersRound second_letters;
    NumbersRound second_numbers;  // two large tiles
    ConundrumRound conundrum;
};

// The set's number: 1 on kFirstDate, counting by date.
// SolveError::date_out_of_range before it, or for a date that does not exist.
[[nodiscard]] Result<int> set_number(std::chrono::year_month_day date);

// Whether a list is big enough for a language to have its own sets. (It must also
// be licensed for distribution, which the list cannot say.) A language whose
// list is not is played in English: pass "en" and the English dictionary.
[[nodiscard]] bool large_enough(const letters::Dictionary& dictionary);

// The seed of round `round` (1 to 5): the 64-bit FNV-1a hash of
// "daily/<version>/<YYYY-MM-DD>/<language>/<round>". Numbers rounds pass "-" for
// the language, so they are the same in every language.
[[nodiscard]] std::uint64_t round_seed(int version, std::chrono::year_month_day date,
                                       std::string_view language, int round);

// The set for a date. `dictionary` is the bundled word list of `language`, never
// a player's own.
// SolveError::unsupported_version for a generator version this build does not
// have, and the errors of set_number and the round generators.
[[nodiscard]] Result<Set> make_set(std::chrono::year_month_day date, std::string_view language,
                                   const letters::Dictionary& dictionary,
                                   int version = kGeneratorVersion,
                                   const std::stop_token& stop = {});

}  // namespace countdown::daily
