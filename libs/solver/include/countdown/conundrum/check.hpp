// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <countdown/letters/check.hpp>
#include <countdown/letters/dictionary.hpp>

#include <cstddef>
#include <expected>
#include <string_view>

namespace countdown::conundrum {

// Checks `word` as an answer to a conundrum showing `scramble`: the same rules
// as a letters round, with every tile used. A word that leaves tiles over is
// therefore too_short. Any word in the list that qualifies is correct.
[[nodiscard]] std::expected<std::size_t, letters::WordFault> check_answer(
    const letters::Dictionary& dictionary, std::string_view scramble, std::string_view word);

}  // namespace countdown::conundrum
