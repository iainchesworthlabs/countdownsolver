# Getting started

## What you'll need

- A **C++23** compiler: GCC 16+, Clang 23+, MSVC toolset 14.51+ (Visual Studio 2026) or AppleClang 17+.
- **CMake 4.0+** and **Ninja**.
- **Git** and **vcpkg**. vcpkg provides [Catch2](https://github.com/catchorg/Catch2)
  for the tests. `builtin-baseline` in `vcpkg.json` pins it to a commit of
  the fork [`iainchesworthlabs/vcpkg`](https://github.com/iainchesworthlabs/vcpkg).
  Set `ICL_VCPKG_STORE` to a directory that your checkouts can share. The first
  configure makes a checkout of that commit there (see
  [Select a vcpkg](#select-a-vcpkg)).
- **Qt 6.12**, if you build the app (the default). Use the official Qt
  packages. A build of Qt from source is large, and on Windows its paths are
  longer than `MAX_PATH`. Install it with
  [`ci/install-qt.ps1`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/ci/install-qt.ps1)
  (Windows) or
  [`ci/install-qt.sh`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/ci/install-qt.sh)
  (Linux and macOS). The two scripts use [aqtinstall](https://github.com/miurahr/aqtinstall).
  See [CI & dependencies](ci.md) for details.
- **For Android builds only**: an Android SDK, the pinned version of the NDK
  and a Qt for Android kit.
- **For iOS builds only**: macOS, Xcode and a Qt for iOS kit. For the two
  mobile systems, see [Building & packaging](building.md).

## Clone

```sh
git clone https://github.com/iainchesworthlabs/countdownsolver
```

## Select a vcpkg

A configure that uses vcpkg selects the checkout in this order
(`cmake/icl/IclVcpkgRoot.cmake`):

1. `CMAKE_TOOLCHAIN_FILE`, if you pass one.
2. `COUNTDOWN_VCPKG_ROOT`, a vcpkg checkout that you manage yourself.
3. `COUNTDOWN_VCPKG_STORE`, or `ICL_VCPKG_STORE` if you did not set it. This
   directory has one checkout for each pinned commit. The first use makes it
   from a shared clone of the fork. Repositories that pin the same commit
   share it.
4. `VCPKG_ROOT`, which CI sets.

If you set none of these, a preset that needs vcpkg stops and lists the options. A
configure with `-DCOUNTDOWN_BUILD_TESTS=OFF` does not need vcpkg.

## Build and run

```sh
# Configure + build the full project (library, Qt app, tests) with a preset.
# Every preset states its build type explicitly: <toolchain>-debug or
# <toolchain>-release, e.g. windows-msvc-debug, linux-gcc-release,
# linux-clang-debug, macos-clang-release, windows-clang-debug.
cmake --preset windows-msvc-debug -DCMAKE_PREFIX_PATH=<qt>/6.12.0/<arch>
cmake --build --preset windows-msvc-debug

# Run the app.
./build/windows-msvc-debug/bin/countdownsolver
```

To build only the solver library and its tests, without Qt:

```sh
cmake --preset linux-gcc-debug -DCOUNTDOWN_BUILD_APP=OFF
cmake --build --preset linux-gcc-debug
ctest --preset linux-gcc-debug
```

The first configure sets up vcpkg. You do not run `vcpkg install`.

For all the presets, the sanitizers and `cpack`, see
[Building & packaging](building.md). For the tests and the coverage floors,
see [Testing & coverage](testing.md).

## Using your own word list

The app includes an English word list of approximately 140,000 words. To use
your own list:

1. Make a text file with one word on each line.
2. Save it as `<config-dir>/words.txt`.
3. Start the app again.
4. In **Settings**, under **Dictionary**, select **Custom**.

On a desktop, `<config-dir>` is:

| Platform | `<config-dir>` |
|---|---|
| Windows | `%APPDATA%\CountdownSolver` |
| macOS | `~/Library/Application Support/CountdownSolver` |
| Linux | `$XDG_CONFIG_HOME/countdown-solver`, or `~/.config/countdown-solver` |

On Android and iOS, it is in the private storage of the app.
