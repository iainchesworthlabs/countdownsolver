# Architecture

All game logic lives in a GUI-free library, `countdown::solver`; a thin
**Qt 6 Quick (QML)** application provides the GUI, wired to the library
through a small `Solver` backend
([`apps/countdownsolver/solver.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/apps/countdownsolver/solver.hpp)).
The QML/visual design lives in
[`apps/countdownsolver/qml/`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/apps/countdownsolver/qml)
— see
[`apps/countdownsolver/DESIGN_SPEC.md`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/apps/countdownsolver/DESIGN_SPEC.md)
for the colour tokens, type scale, and layout rules the QML follows.
The design tokens are the `Theme`, `Motion` and `Metrics` singletons, the
building blocks are in `qml/components/`, and a debug build shows every one of
them in a gallery (`qml/gallery/`, Ctrl+Shift+G or the link at the bottom of
Settings).

```mermaid
flowchart LR
    subgraph GUI["Qt 6 Quick app — apps/countdownsolver/"]
        QML["QML UI\nqml/pages, qml/components"]
        Solver["Solver\nQObject facade"]
        LangMgr["LanguageManager"]
        Prefs["Preferences\ntheme, solver options"]
        Platform["platform/{windows,macos,linux,android,ios}"]
    end
    subgraph LIB["countdown::solver — libs/solver/ (no GUI, no platform code)"]
        Numbers["numbers::NumbersGame"]
        Letters["letters::LettersGame"]
        Conundrum["conundrum::ConundrumGame"]
        Dict["letters::Dictionary"]
    end
    QML <--> Solver
    QML <--> LangMgr
    QML <--> Prefs
    Solver --> Numbers
    Solver --> Letters
    Solver --> Conundrum
    Letters --> Dict
    Solver -. selected by CMake .-> Platform
```

## Layout

```
libs/solver/     countdown::solver — all game logic (no GUI, no platform code)
apps/countdownsolver/     Qt 6 Quick (QML) GUI: solver.* backend + qml/ design
apps/countdownsolver/platform/{windows,macos,linux,android,ios}/   one impl each, chosen by CMake
libs/solver/tests/unit/          unit tests
libs/solver/tests/integration/   integration tests
cmake/               shared CMake modules (strict warnings-as-errors)
cmake/icl/            shared CMake modules (vendored from icl-common-infra)
```

## Sound and haptics

```
qml/Feedback.qml                      Feedback.play("pick"), from any screen
feedback/feedback_controller.*        the event table; honours the two settings
platform/feedback_device.hpp          speaker and vibration motor, one implementation per platform
```

CMake picks the implementation, as it does for `platform.hpp`. Each uses what the system already has, so the app
needs no Qt module for it. Qt Multimedia would have meant adding it to every CI and release job and shipping its
FFmpeg libraries in every package, for twenty clips of under a second each.

| Platform | Sound | Haptics |
|---|---|---|
| Windows | `PlaySound` (winmm); a new sound cuts off the one before | none |
| macOS | System Sound Services (AudioToolbox) | none |
| iOS | System Sound Services, so the ring/silent switch applies | UIKit feedback generators, in `platform/ios/feedback_ios.mm` |
| Android | `SoundPool`, through JNI | `Vibrator`, through JNI; needs the `VIBRATE` permission |
| Linux | `paplay`, `pw-play` or `aplay`, whichever is installed; silent without one | none |
| Web | an HTML audio element | none |

## Design highlights

This project deliberately uses modern **C++23** throughout:

| Feature | Where |
| --- | --- |
| `std::expected` + monadic `and_then` / no exceptions | [`error.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/error.hpp), [`numbers_game.cpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/src/numbers/numbers_game.cpp) |
| Deducing `this` fluent builders | [`numbers_game.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/numbers/numbers_game.hpp), [`letters_game.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/letters/letters_game.hpp) |
| `if consteval` compile-time vs runtime branching | [`frequencies.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/letters/frequencies.hpp) |
| `views::zip` / `stride` / `enumerate` / `transform` + `ranges::to` | [`dictionary.cpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/src/letters/dictionary.cpp), [`solution.cpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/src/numbers/solution.cpp) |
| Platform code selected by CMake, **no `#ifdef`** | [`apps/countdownsolver/platform/`](https://github.com/iainchesworthlabs/countdownsolver/tree/develop/apps/countdownsolver/platform) |
| Build-time git version stamp | [`GenerateVersion.cmake`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/cmake/GenerateVersion.cmake), [`version.hpp.in`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/version.hpp.in) |

Because the solver has no dependency on Qt or any GUI toolkit, it's
unit-tested entirely on its own (see [Testing & coverage](testing.md)) and
could be dropped into a different frontend without touching a line of
game logic.

## Game engine

The parts of the library that the game modes need, described in
[Engine requirements](product/engine-requirements.md). None of them reads a clock, a file or any
global state: the date, the seed and the word list are arguments, and the same arguments give the
same result on every platform. The long-running ones take a `std::stop_token`.

| Header (under `countdown/`) | What it holds |
| --- | --- |
| `random.hpp` | `Random`, a seeded SplitMix64 generator with its own `below` and `shuffle`. The only source of randomness; standard distributions are not used because their output differs between standard libraries. |
| `numbers/check.hpp` | `check_answer`: a player's working, move by move, against the tiles and the rules, with the first bad move and why. |
| `letters/check.hpp`, `conundrum/check.hpp` | Whether a typed word counts, and if not which rule it breaks. Words are compared as folded letters (`letter_slots`). |
| `scoring.hpp` | Points for each round type, and Host's rule that only the best answer scores: who has to show an answer next, and the points once settled. |
| `numbers/search.hpp` | `best_solution`, `all_solutions` (every distinct one, shortest first) and `fewest_steps` for every target. A separate search from `NumbersGame::solve`, which keeps its own results: it builds the values each subset of tiles can make once, instead of trying every order of steps. |
| `difficulty.hpp` | `Difficulty`, every threshold in one place, and one `rate_*` function per round type, used by the generators and by Solve. |
| `letters/draw.hpp` | `draw_rack`, and `RackBuilder` for choosing vowel or consonant a tile at a time. |
| `rounds.hpp` | `generate_letters`, `generate_numbers`, `generate_target` and `generate_conundrum` at a chosen difficulty. A generated numbers round can always be solved exactly. |
| `daily.hpp` | `daily::make_set`: the five rounds for a date and language. The caller passes the player's local date. |
| `statistics.hpp` | Current and best streak, and totals by round type, from a history the app keeps. |

## Game backend

`apps/countdownsolver/game/` and `async/` put the engine in front of QML. Nothing in them draws.

| Object (QML name) | What it does |
| --- | --- |
| `Game` (`game`) | Deals rounds, checks and scores what a player enters, builds the Daily set, scores Host rounds and prepares the reveal. It keeps no round state: the screens hold the round and the answers so far. A round is a plain map, `{ type, tiles, ... }`. |
| `GameStore` (`gameStore`) | The Daily history and the Daily round under way, the statistics, and the Host game under way, in the same `QSettings` store as the settings but under `data/*` keys no earlier release used. The data is versioned (`data/version`). A value it cannot read is copied to `<key>.unreadable` and not used; data from a newer version is left alone and read-only. |
| `RoundClock` (QML type) | One round's clock. It keeps the moment the round started, so a late tick cannot make it drift, a pause comes off exactly, and Daily can start it again after the app was closed. |
| `Preferences` | Gains `clockSeconds` (30, 60 or 0 for no clock) and `difficulty`, which apply to Play, Daily and Host. |

Anything that scans a word list or searches numbers goes through `run_async()`: the call returns an
id and `Game::finished(id, result)` follows. With threads (every build but the browser) the work
runs on the thread pool. In the browser it runs on the page's one thread just after the call
returns, as the Numbers solve already does, so the page does not respond for that moment and the
screen shows its "working" state first. Which implementation is built is chosen by CMake
(`async/threaded`, `async/single_thread`). Workers hold the word list by `shared_ptr`, so a change of
language cannot pull it out from under them.

`ShareService` (`shareService`) hands a result to the platform: `platform/share_device.hpp` has one
implementation for each. iOS opens the share sheet with the text and the image; Android opens its chooser
with the text (sharing the image too needs a `FileProvider`, which is not set up); the browser calls
`navigator.share` with the text, or writes it to the clipboard; Windows, macOS and Linux share one
implementation (`platform/desktop/`) that puts the text and the image on the clipboard.

A header from the library that has a member called `slots` must be included before any Qt header
(Qt's `slots` keyword macro breaks it); `game.cpp` does that and `game.hpp` only declares.

Daily's first date is `daily::kFirstDate` in the library, a placeholder (2027-01-01) until the
release date is known. Before it there is no set; in a debug build the `COUNTDOWN_TODAY` environment
variable (`YYYY-MM-DD`) stands in for today's date.

## Design decisions

The choices above aren't arbitrary — here's the reasoning, for anyone
extending the code and deciding whether to follow the same pattern or
break from it.

**`std::expected` over exceptions.** Every fallible library operation
returns `Result<T>` — an alias for `std::expected<T, SolveError>`
([`error.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/error.hpp))
— rather than throwing. Call sites compose results with the C++23 monadic
operations (`and_then`, `transform`, `or_else`) instead of try/catch, and
every possible failure is visible in a function's signature. New fallible
operations should extend `SolveError` and return `Result<T>`, not throw.

**Deducing-`this` fluent builders.** `NumbersGame` and `LettersGame`
([`numbers_game.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/numbers/numbers_game.hpp),
[`letters_game.hpp`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/libs/solver/include/countdown/letters/letters_game.hpp))
use C++23's deducing `this` so each `with_*` setter is written once as a
template and still returns the right reference category (const/non-const,
lvalue/rvalue) for whatever it was called on — no hand-duplicated
overload sets.

**Platform code selected by CMake, not `#ifdef`.**
[`apps/countdownsolver/CMakeLists.txt`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/apps/countdownsolver/CMakeLists.txt)
picks exactly one of `platform/{windows,macos,linux,android,ios}/platform_*.cpp`
at configure time based on the target OS; each implements the same
`platform.hpp` interface. App code calls that interface and never
branches on OS at compile time — a new platform means adding one file,
not sprinkling `#ifdef`s through existing ones. `ANDROID`/`IOS` are
checked ahead of `WIN32`/`APPLE`/`UNIX` in that file, since CMake sets
`ANDROID` alongside `UNIX` and `IOS` alongside `APPLE` when
cross-compiling for those targets — checking the mobile flags first
avoids matching the wrong branch.

**GUI/library split.** `countdown::solver` has zero Qt or GUI dependency
by design, which is what makes it independently unit-testable (see
[Testing & coverage](testing.md)) and reusable behind a different
frontend. The Qt Quick app is deliberately kept thin — a `Solver` backend
plus QML presentation — so game logic changes never touch UI code and
vice versa.

**Dependencies: vcpkg pinned, Qt prebuilt.** vcpkg is pinned by the
`builtin-baseline` commit in `vcpkg.json` and checked out from the
organisation's fork, so the C++ dependency set (currently just Catch2) is
reproducible. Qt is
installed as an official prebuilt package instead of built from source —
seen in [Getting started](getting-started.md) and
[CI & dependencies](ci.md) — because a from-source Qt build is both huge
and, on Windows, prone to exceeding `MAX_PATH`. Together these keep "clone
and build" close to a one-command experience across all three platforms.
