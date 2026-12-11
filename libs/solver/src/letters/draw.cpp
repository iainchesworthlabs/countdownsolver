// SPDX-FileCopyrightText: 2026 Iain Chesworth
// SPDX-License-Identifier: GPL-3.0-or-later
#include <countdown/letters/draw.hpp>

#include <algorithm>

namespace countdown::letters {
namespace {

struct Pools {
    std::vector<int> vowels;
    std::vector<int> consonants;
};

// Slots in order, each as often as its weight. Without a vowel rule there is one
// pool, returned as the consonants.
[[nodiscard]] Pools pools_of(const Alphabet& alphabet) {
    Pools pools;
    const bool split = !alphabet.vowel_consonant_splits.empty();
    for (std::size_t slot = 0; slot < alphabet.size; ++slot) {
        std::vector<int>& pool = split && alphabet.is_vowel[slot] ? pools.vowels : pools.consonants;
        pool.insert(pool.end(), static_cast<std::size_t>(alphabet.letter_weights[slot]),
                    static_cast<int>(slot));
    }
    return pools;
}

void move_front(const std::vector<int>& from, int count, std::vector<int>& to) {
    const auto n = std::min(static_cast<std::size_t>(count), from.size());
    to.insert(to.end(), from.begin(), from.begin() + static_cast<std::ptrdiff_t>(n));
}

}  // namespace

std::string draw_rack(const Alphabet& alphabet, Random& random) {
    Pools pools = pools_of(alphabet);
    std::vector<int> rack;

    // The order of these draws is part of the Daily generator: changing it
    // changes the sets.
    const auto& splits = alphabet.vowel_consonant_splits;
    if (!splits.empty()) {
        const auto [vowels, consonants] =
            splits[static_cast<std::size_t>(random.below(splits.size()))];
        random.shuffle(pools.vowels);
        random.shuffle(pools.consonants);
        move_front(pools.vowels, vowels, rack);
        move_front(pools.consonants, consonants, rack);
        random.shuffle(rack);
    } else {
        random.shuffle(pools.consonants);
        move_front(pools.consonants, static_cast<int>(alphabet.rack_size), rack);
    }

    std::string text;
    for (const int slot : rack) {
        text += alphabet.display_letters[static_cast<std::size_t>(slot)];
    }
    return text;
}

RackBuilder::RackBuilder(const Alphabet& alphabet)
    : glyphs_(alphabet.display_letters),
      splits_(alphabet.vowel_consonant_splits),
      rack_size_(alphabet.rack_size) {
    Pools pools = pools_of(alphabet);
    vowel_pool_ = std::move(pools.vowels);
    consonant_pool_ = std::move(pools.consonants);
}

bool RackBuilder::allows(LetterKind kind) const {
    const bool vowel = kind == LetterKind::vowel;
    if (complete() || (vowel ? vowel_pool_ : consonant_pool_).empty()) {
        return false;
    }
    const int vowels = vowels_ + (vowel ? 1 : 0);
    const int consonants = consonants_ + (vowel ? 0 : 1);
    return std::ranges::any_of(splits_, [&](const auto& split) {
        return split.first >= vowels && split.second >= consonants;
    });
}

void RackBuilder::take(std::vector<int>& pool, Random& random, std::vector<int>& into) {
    const auto at = static_cast<std::ptrdiff_t>(random.below(pool.size()));
    into.push_back(pool[static_cast<std::size_t>(at)]);
    pool.erase(pool.begin() + at);
}

bool RackBuilder::add(LetterKind kind, Random& random) {
    if (!allows(kind)) {
        return false;
    }
    const bool vowel = kind == LetterKind::vowel;
    std::vector<int> drawn;
    take(vowel ? vowel_pool_ : consonant_pool_, random, drawn);
    (vowel ? vowels_ : consonants_) += 1;
    tiles_.push_back(glyphs_[static_cast<std::size_t>(drawn.front())]);
    return true;
}

void RackBuilder::fill(Random& random) {
    if (complete()) {
        return;
    }
    std::vector<int> drawn;
    if (!splits_.empty()) {
        // One of the splits the tiles so far can still become.
        std::vector<std::pair<int, int>> reachable;
        std::ranges::copy_if(splits_, std::back_inserter(reachable), [&](const auto& split) {
            return split.first >= vowels_ && split.second >= consonants_;
        });
        const auto [vowels, consonants] =
            reachable[static_cast<std::size_t>(random.below(reachable.size()))];
        while (vowels_ < vowels && !vowel_pool_.empty()) {
            take(vowel_pool_, random, drawn);
            ++vowels_;
        }
        while (consonants_ < consonants && !consonant_pool_.empty()) {
            take(consonant_pool_, random, drawn);
            ++consonants_;
        }
        random.shuffle(drawn);
    } else {
        while (tiles_.size() + drawn.size() < rack_size_ && !consonant_pool_.empty()) {
            take(consonant_pool_, random, drawn);
        }
    }
    for (const int slot : drawn) {
        tiles_.push_back(glyphs_[static_cast<std::size_t>(slot)]);
    }
}

std::string RackBuilder::rack() const {
    std::string text;
    for (const std::string& tile : tiles_) {
        text += tile;
    }
    return text;
}

}  // namespace countdown::letters
