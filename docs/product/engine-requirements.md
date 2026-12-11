# Engine requirements

The library work the [product specification](spec.md) needs, all in `libs/solver` (`countdown::solver`). Each item can be
built test-first; its acceptance criteria are the tests to write.

## Ground rules

- No Qt, no platform code, no `#if` on platform or compiler. C++23; expected failures return `std::expected`.
- No clock, file or global random state inside these functions. The date, the seed and the word list are arguments.
- The same arguments give the same result on MSVC, GCC, Clang, AppleClang and Emscripten.
- No function requires threads. Long-running ones take a `std::stop_token` and return promptly with a "cancelled"
  error once stop is requested.
- What exists keeps its behaviour: `NumbersGame::solve`, `Dictionary::best_words`, `find_matches` and
  `ConundrumGame::solve` return what they return today, and their tests are not edited. New behaviour is new API.

## What exists today

One numbers solution (the first closest found), every word in a rack, every anagram, per-language alphabets with letter
weights and vowel and consonant splits. There is no answer checking, scoring, difficulty, enumeration of solutions or
seeded generation in the library. Random racks and conundrums are made in `apps/countdownsolver/solver.cpp` and random numbers games
in `NumbersPage.qml`, none of them reproducible.

## E1. Reproducible random numbers

A generator seeded with a 64-bit value. `std::` distributions and `std::shuffle` are not used, because their output
differs between standard libraries.

- **Generator:** SplitMix64.
- **Integer below `n`:** draw `r` until `r >= (2^64 - n) mod n`, then return `r mod n`.
- **Shuffle:** for `i` from `size - 1` down to `1`, swap element `i` with element `below(i + 1)`.

Accept when:

- Seed 0 first yields `0xE220A8397B1DCDAF`.
- Fixed vectors for `below` and `shuffle` pass on every CI platform.
- `below(1)` is 0, and 100,000 draws of `below(6)` put each value within 5% of a sixth.

## E2. Letter draw

- The pool holds each letter as many times as its `letter_weights` entry; drawing is without replacement.
- Interactive: a rack under construction accepts "vowel" or "consonant", reports which are still allowed, and can be
  filled at random.
- Whole rack: where the alphabet has splits, pick one with `below(count)`, shuffle the vowel pool and then the
  consonant pool, take from each, and shuffle the rack. Where it has none, shuffle the whole pool and take
  `rack_size`.

Accept when, for every bundled alphabet and 10,000 seeds:

- The rack has `rack_size` letters, none more often than its weight.
- Where splits exist, the vowel count matches one of them, and no sequence of allowed interactive choices can end
  outside them.
- A given seed always gives the same rack.

## E3. Numbers draw

- Inputs: seed, large count (0 to 4, or random with each equally likely) and difficulty.
- Shuffle `{25, 50, 75, 100}` and take the large count; shuffle two each of 1 to 10 and take the rest.
- Compute, for every target from 101 to 999, the fewest steps that reach it exactly (E6). Pick the target with
  `below` from those matching the difficulty, in ascending order. If none match and the tiles were drawn here, draw new
  tiles. If the caller supplied the tiles, use the nearest difficulty that has a target, preferring the easier.

Accept when:

- Tiles are always legal for the large count.
- Every generated target has an exact solution with the number of steps its difficulty names.
- Tiles that reach no target at all from 101 to 999 give an error rather than looping.

## E4. Conundrum draw

- Candidates are the words of rack length whose letters make no other word in the list, in the dictionary's order.
- Pick one with `below`, then shuffle until the scramble differs from the word and matches the difficulty (E6). After
  100 shuffles, accept the next one that differs from the word.

Accept when:

- Over 1,000 seeds on the English list the scramble has exactly one solution and never equals it.
- A list with no candidate, or whose only candidates cannot be scrambled (all one letter), returns an error.

## E5. Letters round with a difficulty

Draw racks (E2) until one has a longest word of at least 5 letters and matches the difficulty (E6), up to 200 racks.
Then accept the 200th and report the difficulty it actually has.

Accept when:

- On the English list, at least 99 of 100 seeds match the requested difficulty for each of the three.
- A list that can satisfy nothing still returns after 200 racks.

## E6. Difficulty rating

One function per round type, used by the generators and by Solve.

| Round | Measure | Easy | Normal | Hard |
|---|---|---|---|---|
| Letters | `L` = longest word length; `n` = words of length `L - 1` or more | `L >= 7` and `n >= 10` | otherwise | `L <= 5` or `n <= 3` |
| Numbers | `d` = fewest steps to the exact target | `d <= 3` | `d = 4` | `d >= 5` |
| Conundrum | `r` = longest run of the answer's letters that appears unbroken in the scramble | `r >= 3` | `r = 2` | `r <= 1` |

Hard is tested first for letters. A numbers round with no exact solution is rated "no exact solution". A generated
numbers round also needs `d >= 2`.

The thresholds are constants in one place. The session that builds this reports how often each band occurs on the
English list and proposes changes if a band is rare. Once Daily has shipped, changing them is a new generator version
(E10).

Accept when:

- Hand-picked examples on both sides of each boundary rate as the table says.
- Numbers ratings agree with the shortest solution from E9.

## E7. Answer checking

**Words.** Given a rack, a word and a minimum length, return valid with its length, or one reason, tested in this
order: unrecognised character; too short; not on the rack; not in the word list. Both the word and the list are
compared as folded letter sequences. A conundrum check also requires every tile to be used.

**Numbers.** Given the tiles, a list of steps and the declared number, check that each step uses two numbers that are
available at that point (a tile or an earlier result, each once), obeys `numbers::apply`, and that the declared number
is available at the end. Return the value, or the index of the first bad step and why.

Accept when:

- Every word `find_matches` returns for a rack checks as valid.
- Each reason has a test, including folding cases: French accents and *œ*, German *ä* against *a*, Hebrew final forms.
- Reusing a tile, using a number not yet made, a zero or negative result, and an inexact division are each refused.
- A declared tile with no steps is valid.
- A fuzz target covers both checks.

## E8. Scoring

Pure functions implementing the [specification's rules](spec.md#the-three-round-types):

- `letters(length, rack_size)`: `length`, doubled when it equals `rack_size`; 0 below the minimum.
- `numbers(answer, target)`: 10, 7, 5 or 0 by distance; no answer scores 0.
- `conundrum(correct)`: 10 or 0.
- **Group** (Host): from each player's declared claim and the check result, return who must show an answer next and,
  when settled, each player's points.

Accept when:

- Distances 0, 1, 5, 6, 10 and 11, above and below, score correctly; a 9-letter word scores 18 and an 8-letter one 8.
- Group cases pass: a tie that all score; a best claim that fails so the next is checked; one above and one below the
  target at the same distance; nobody valid; claims more than 10 away score nothing.

## E9. All solutions

Return every distinct way to reach the target, or, if it cannot be reached, every distinct way to reach the closest
values, each as steps, shortest first, with the total count.

Two solutions are the same when their expressions are equal after each chain of additions and subtractions is reduced
to the multiset of terms added and the multiset subtracted, each chain of multiplications and divisions likewise, and
tiles are compared by value. So `(25 + 5) - 3` equals `(25 - 3) + 5`. A solution never contains a step whose result it
does not use.

The caller may cap how many are returned; the count is still of all of them.

Accept when:

- Small cases with a hand-counted set match exactly, including duplicate tiles.
- Every returned solution passes E7 and no two are the same.
- The first has the fewest steps possible.
- The order is the same on every run and platform.

## E10. Daily set

A function from `(date, language, generator version)` to the five rounds in [The set](spec.md#the-set).

- The seed for round `i` (1 to 5) is the 64-bit FNV-1a hash of `daily/<version>/<YYYY-MM-DD>/<language>/<i>`. For
  numbers rounds `<language>` is `-`.
- A language without a large enough word list is passed as `en`.
- All rounds are generated at Normal difficulty with E3, E4 and E5.
- The set number is the days from the first Daily date, plus 1. The first date is one constant.

Accept when:

- Golden files for at least 30 dates match on every CI platform, including WebAssembly once it builds.
- Numbers rounds are identical across languages; letters rounds differ between languages with their own lists.
- 29 February and year boundaries work; a date before the first returns an error.
- The golden files name the generator version and a checksum of the word list, so that a change to either fails the
  test until the version is raised.

## E11. Streaks and statistics

Pure functions over a history of completed dates and round results: current streak, best streak (as defined in
[Streaks](spec.md#streaks)) and the totals in [Saved data](spec.md#saved-data). The app owns reading and writing.

Accept when:

- Cases pass for: empty history; today done; only yesterday done; a one-day gap; a run across a year end; a history
  holding a date after today.

## E12. Performance budgets

Measured single-threaded in a release build, with the English list. "Phone" is a mid-range Android phone from about
2021; "web" is the WebAssembly build in a browser on that phone.

| Operation | Phone | Web |
|---|---|---|
| Load the dictionary | 1 s | 2 s |
| Check a word or a numbers answer | 5 ms | 10 ms |
| All words in a rack | 100 ms | 200 ms |
| Best numbers solution, any input, including an unreachable target | 500 ms | 1 s |
| All solutions, any input | 2 s | 4 s |
| Generate one round | 500 ms | 1 s |
| Generate a Daily set | 2 s | 4 s |
| Stop after cancellation is requested | 50 ms | 50 ms |
| Memory held by the dictionary | 50 MB | 50 MB |

Accept when:

- `libs/solver/bench` covers each timed row with fixed worst-case inputs.
- On a desktop CI machine each takes less than a fifth of the phone budget, as a stand-in until the figures are
  measured on a phone and in a browser. The session records the measurements.

The present numbers search has no memoisation or pruning of repeated states, so E3, E9 and E12 are likely to need a
new search. It lives beside the existing one.

## Order of work

E1; then E7 and E8, which need nothing else; then E9 and E6; then E2 to E5; then E10 and E11. E12 applies throughout.

The English word list is to be replaced before Daily ships ([decision 4](spec.md#decisions)). E10's golden files are
made again with the new list.
