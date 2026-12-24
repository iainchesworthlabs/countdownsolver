# CountdownSolver

[![CI](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/ci.yml/badge.svg)](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/ci.yml)
[![CodeQL](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/codeql.yml/badge.svg)](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/codeql.yml)
[![OSV-Scanner](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/osv-scanner.yml/badge.svg)](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/osv-scanner.yml)
[![Zizmor](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/zizmor.yml/badge.svg)](https://github.com/iainchesworthlabs/countdownsolver/actions/workflows/zizmor.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/iainchesworthlabs/countdownsolver/badge)](https://scorecard.dev/viewer/?uri=github.com/iainchesworthlabs/countdownsolver)
[![Docs](https://img.shields.io/badge/docs-published-2f7d7b)](https://iainchesworthlabs.github.io/countdownsolver/)
[![C++23](https://img.shields.io/badge/C%2B%2B-23-blue)](docs/architecture.md)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue)](LICENSE)

Countdown Solver is a free word and number puzzle game that includes a solver. It has the three round types of the UK
television programme [Countdown](https://en.wikipedia.org/wiki/Countdown_(game_show)):

- **Numbers.** Use six numbers and `+ - x /` to make a target from 100 to 999.
- **Letters.** Find the longest word that nine letters can make.
- **Conundrum.** Find the one word that uses all nine scrambled letters.

**Play** gives you a round with a timer. **Daily** is one set of rounds each day. **Host** is a board and a scoreboard for a
game with friends. **Solve** shows all the solutions of a puzzle that you type.

Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown, its
broadcaster or its producers.

![Numbers page, solved](docs/assets/screenshots/numbers.png)

More screenshots and the full documentation are at
**[iainchesworthlabs.github.io/countdownsolver](https://iainchesworthlabs.github.io/countdownsolver/)**.

## Technical information

The game logic is in a library with no user interface, `countdown::solver`.
The screens are a **Qt 6 Quick (QML)** app. They use the library through the
`Solver` class (`apps/countdownsolver/solver.hpp`).
[Architecture](https://iainchesworthlabs.github.io/countdownsolver/architecture/)
tells you about the C++23 features that it uses and the layout of the source
tree.

## Build the app

```sh
git clone https://github.com/iainchesworthlabs/countdownsolver
cd countdownsolver
export ICL_VCPKG_STORE=~/vcpkg-store   # a directory of your choice
cmake --preset windows-msvc-debug -DCMAKE_PREFIX_PATH=<qt>/6.12.1/<arch>
cmake --build --preset windows-msvc-debug
./build/windows-msvc-debug/bin/countdownsolver
```

You must have a C++23 compiler, CMake 4 or newer, Ninja and Qt 6.12.
[Getting started](https://iainchesworthlabs.github.io/countdownsolver/getting-started/)
gives the full requirements and the presets for each platform. The first
configure puts a checkout of the vcpkg fork in `ICL_VCPKG_STORE`.

To build only the solver library and its tests, without Qt:

```sh
cmake --preset linux-gcc-debug -DCOUNTDOWN_BUILD_APP=OFF
cmake --build --preset linux-gcc-debug
ctest --preset linux-gcc-debug
```

## Documentation

| | |
| --- | --- |
| [How to play](https://iainchesworthlabs.github.io/countdownsolver/how-to-play/) | The rules of each round, and its results |
| [Getting started](https://iainchesworthlabs.github.io/countdownsolver/getting-started/) | Requirements, cloning, first build |
| [Building & packaging](https://iainchesworthlabs.github.io/countdownsolver/building/) | All the presets, sanitizers, `cpack` |
| [Testing & coverage](https://iainchesworthlabs.github.io/countdownsolver/testing/) | TDD, test layers, the coverage floors |
| [Architecture](https://iainchesworthlabs.github.io/countdownsolver/architecture/) | C++23 highlights, source layout |
| [Contributing](https://iainchesworthlabs.github.io/countdownsolver/CONTRIBUTING/) | Branching model, code style, PR process |

## Contributing

To help with the project, read
[CONTRIBUTING.md](https://iainchesworthlabs.github.io/countdownsolver/CONTRIBUTING/)
first. It tells you about the branches (`develop` for daily work, `main` for
releases only) and the review of pull requests. Also read the
[Code of Conduct](https://iainchesworthlabs.github.io/countdownsolver/CODE_OF_CONDUCT/).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
