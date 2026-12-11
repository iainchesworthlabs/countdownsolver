// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/difficulty.hpp>
#include <countdown/error.hpp>
#include <countdown/letters/alphabet.hpp>
#include <countdown/letters/dictionary.hpp>
#include <countdown/random.hpp>

#include <cstddef>
#include <optional>
#include <span>
#include <stop_token>
#include <string>
#include <vector>

// Generating rounds at a chosen difficulty. The same arguments, with `random` in
// the same state, give the same round on every platform. Each returns
// SolveError::cancelled once `stop` is requested.

namespace countdown {

struct LettersRound {
    std::string rack;
    Difficulty difficulty = Difficulty::normal;  // what the rack actually is

    [[nodiscard]] friend bool operator==(const LettersRound&, const LettersRound&) = default;
};

struct NumbersRound {
    std::vector<int> tiles;
    int target = 0;
    int fewest_steps = 0;  // the shortest exact solution
    Difficulty difficulty = Difficulty::normal;

    [[nodiscard]] friend bool operator==(const NumbersRound&, const NumbersRound&) = default;
};

struct ConundrumRound {
    std::string scramble;
    std::string answer;  // the only word in the list that uses every tile
    Difficulty difficulty = Difficulty::normal;

    [[nodiscard]] friend bool operator==(const ConundrumRound&, const ConundrumRound&) = default;
};

inline constexpr int kLettersAttempts = 200;
inline constexpr std::size_t kShortestAcceptableWord = 5;

// A rack whose longest word has at least five letters and which has the wanted
// difficulty. If 200 racks do not give one, the 200th is returned with the
// difficulty it has, as happens with a small word list.
[[nodiscard]] Result<LettersRound> generate_letters(const letters::Dictionary& dictionary,
                                                    Random& random, Difficulty difficulty,
                                                    const std::stop_token& stop = {});

// Six tiles with `large_count` of them large (0 to 4; nullopt picks one at
// random) and a target from 101 to 999 that they can make exactly, in as many
// steps as the difficulty names and never fewer than two.
[[nodiscard]] Result<NumbersRound> generate_numbers(Random& random, std::optional<int> large_count,
                                                    Difficulty difficulty,
                                                    const std::stop_token& stop = {});

// A target for tiles the player chose. If they reach none at the wanted
// difficulty, the nearest difficulty that has one is used, the easier first.
// SolveError::no_solution if they reach no target from 101 to 999.
[[nodiscard]] Result<NumbersRound> generate_target(Random& random, std::span<const int> tiles,
                                                   Difficulty difficulty,
                                                   const std::stop_token& stop = {});

// The words a dictionary can set as conundrums: those as long as the rack whose
// letters make no other word in the list, in the dictionary's order. Finding
// them reads the whole list, so keep one to deal several rounds.
class ConundrumDeck {
public:
    explicit ConundrumDeck(const letters::Dictionary& dictionary);

    [[nodiscard]] std::size_t size() const noexcept { return words_.size(); }

    // One of the words, scrambled so that it never reads as the answer.
    // SolveError::no_solution if there is no word.
    [[nodiscard]] Result<ConundrumRound> deal(Random& random, Difficulty difficulty,
                                              const std::stop_token& stop = {}) const;

private:
    struct Word {
        std::string spelling;
        std::string slots;  // its letters, in order
    };

    letters::Alphabet alphabet_;
    std::vector<Word> words_;
};

// ConundrumDeck(dictionary).deal(random, difficulty, stop).
[[nodiscard]] Result<ConundrumRound> generate_conundrum(const letters::Dictionary& dictionary,
                                                        Random& random, Difficulty difficulty,
                                                        const std::stop_token& stop = {});

}  // namespace countdown
