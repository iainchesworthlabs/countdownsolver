# Countdown Solver

Countdown Solver is a free word and number puzzle game that includes a solver. It has the three round types of the UK
television programme [Countdown](https://en.wikipedia.org/wiki/Countdown_(game_show)):

- **Numbers.** You have six numbers and a target from 100 to 999. Use `+ - x /` to make the target. Use each number one
  time at most, without fractions or negative numbers.
- **Letters.** You have nine letters. Find the longest word that they can make.
- **Conundrum.** You have nine scrambled letters. Find the one word that uses all of them.

There are four modes:

- **Play** gives you a round with a timer. Then the solver shows the best answer.
- **Daily** is one set of five rounds each day. The tiles are the same for all players of the same language.
- **Host** is a board and a scoreboard for 2 to 8 players in the same room.
- **Solve** shows all the solutions of a puzzle that you type.

![Numbers page](assets/screenshots/numbers.png)

## Try it

[Play in your browser](https://iainchesworthlabs.com/countdownsolver/app/). You do not have to install the app or make an
account.

For an iPhone or iPad, [get the app from the App Store](https://apps.apple.com/app/id6828324666).

For a computer or an Android device, get a build from the
[releases](https://github.com/iainchesworthlabs/countdownsolver/releases) of the project, or build it from the source.
[Getting started](getting-started.md) tells you how. [How to play](how-to-play.md) tells you about each round and its
results.

## The screens of the app

=== "Letters"

    ![Letters page](assets/screenshots/letters.png)

=== "Conundrum"

    ![Conundrum page](assets/screenshots/conundrum.png)

=== "Settings"

    ![Settings page](assets/screenshots/settings.png)

## Also on Android

The same app operates on Android phones and tablets, in portrait and in landscape. On a small screen, a bar at the bottom
replaces the sidebar. The releases do not include an iOS build at this time. For more data, see
[Building & packaging](building.md#supported-platforms).

=== "Tablet · landscape"

    ![Numbers page in the tablet layout, landscape orientation](assets/screenshots/mobile-tablet-landscape.png)

=== "Tablet · portrait"

    ![Numbers page in the tablet layout, portrait orientation](assets/screenshots/mobile-tablet-portrait.png)

=== "Phone · landscape"

    ![Numbers page in the phone layout, landscape orientation](assets/screenshots/mobile-phone-landscape.png)

=== "Phone · portrait"

    ![Numbers page in the phone layout, portrait orientation](assets/screenshots/mobile-phone-portrait.png)

## Technical information

The game logic is in a small C++23 library, `countdown::solver`. The library has no user interface, no code for one
platform and no dependencies, and it has its own unit tests. The screens are a Qt 6 Quick (QML) app that uses the library.
[Architecture](architecture.md) gives more data.

## License

CountdownSolver is free and open source under the
[GPL-3.0-or-later](https://github.com/iainchesworthlabs/countdownsolver/blob/main/LICENSE)
license. To help with the project, read [Contributing](CONTRIBUTING.md).
