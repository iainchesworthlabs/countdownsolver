// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/statistics.hpp>

#include <algorithm>
#include <vector>

namespace countdown::statistics {
namespace {

using std::chrono::days;
using std::chrono::sys_days;

// The valid dates as day counts, sorted and without repeats, so that
// "consecutive" is a difference of one across month and year ends.
std::vector<sys_days> distinct_days(std::span<const std::chrono::year_month_day> dates) {
    std::vector<sys_days> result;
    result.reserve(dates.size());
    for (const auto& date : dates) {
        if (date.ok()) {
            result.emplace_back(date);
        }
    }
    std::ranges::sort(result);
    const auto repeats = std::ranges::unique(result);
    result.erase(repeats.begin(), repeats.end());
    return result;
}

void add(RoundTotals& total, const RoundResult& result) noexcept {
    ++total.played;
    total.points += result.points;
    if (result.maximum_points > 0 && result.points == result.maximum_points) {
        ++total.full_points;
    }
}

}  // namespace

int current_streak(std::span<const std::chrono::year_month_day> completed,
                   std::chrono::year_month_day today) {
    if (!today.ok()) {
        return 0;
    }
    const auto history = distinct_days(completed);
    const sys_days now{today};

    // Walk back from the latest completed date that is not in the future.
    auto it = std::ranges::upper_bound(history, now);
    if (it == history.begin()) {
        return 0;
    }
    --it;
    if (now - *it > days{1}) {
        return 0;
    }
    int streak = 1;
    while (it != history.begin() && *it - *(it - 1) == days{1}) {
        --it;
        ++streak;
    }
    return streak;
}

int best_streak(std::span<const std::chrono::year_month_day> completed) {
    const auto history = distinct_days(completed);
    int best = 0;
    int run = 0;
    for (std::size_t i = 0; i < history.size(); ++i) {
        run = i > 0 && history[i] - history[i - 1] == days{1} ? run + 1 : 1;
        best = std::max(best, run);
    }
    return best;
}

Totals totals(std::span<const RoundResult> results) noexcept {
    Totals sum;
    for (const auto& result : results) {
        switch (result.type) {
            case RoundType::letters:
                add(sum.letters, result);
                sum.longest_word = std::max(sum.longest_word, result.word_length);
                break;
            case RoundType::numbers:
                add(sum.numbers, result);
                if (result.exact) {
                    ++sum.exact_numbers;
                }
                break;
            case RoundType::conundrum:
                add(sum.conundrum, result);
                break;
        }
    }
    return sum;
}

}  // namespace countdown::statistics
