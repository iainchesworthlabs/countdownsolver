# Building & packaging

## Supported platforms

What's actually built and tested by CI — see
[CI & dependencies](ci.md) for the exact matrix:

| Platform | Architecture | Build | Run (packaged build) |
| --- | --- | --- | --- |
| Windows | x64 | MSVC toolset 14.51+ (Visual Studio 2026), tested on Windows Server 2025 | `.zip` or NSIS installer; Qt runtime is bundled, nothing extra to install |
| macOS | arm64 (Apple Silicon) | AppleClang, tested on macOS 26 | `.zip` or `.dmg`; Qt runtime is bundled. Intel Macs aren't covered by CI |
| Linux | x64 | GCC 16 or Clang 23, tested on Ubuntu 26.04 | `.deb`, `.rpm`, `.tar.gz` or `.zip`; Qt runtime is bundled. Needs glibc 2.39 or newer: Ubuntu 24.04 and Debian 13 are the systems it is checked against |
| Android | arm64-v8a | CI-verified via the `android-arm64-v8a-debug` preset (Qt's Android kit). Tablet and phone, portrait and landscape | Signed APK/AAB via `release.yml`'s `android-release` job (needs maintainer-supplied keystore secrets — see [CI & dependencies](ci.md#signed-android-release-packaging)); proven end-to-end against a real tagged release (`v0.2.0-beta.1`), installed and driven on a real emulator across all four form factors. See [Installing](installing.md#android) |
| iOS | device (arm64) | CI-verified via the `ios-debug` preset (Qt's iOS kit), unsigned. Targets iPhone and iPad, all orientations — same breadth as Android | Not in the files of a release. A release sends the build to App Store Connect. See [Installing](installing.md#iphone-and-ipad) |

`countdown::solver` itself (`-DCOUNTDOWN_BUILD_APP=OFF`) has no GUI or
platform-specific code — see [Architecture](architecture.md) — so it isn't
restricted to this table; any C++23 compiler with CMake 4+ and Ninja
should work even where the full GUI app isn't verified.

**Running Linux packages**: every Linux package carries its own Qt, in
`/usr/lib/countdownsolver` (the `.zip` and `.tar.gz` hold the same tree and run
from wherever they are unpacked, with `usr/bin/countdownsolver`). The `.deb` and
`.rpm` depend only on the system libraries Qt's X11 and OpenGL support loads, so
they install on **Ubuntu 24.04, Debian 13 and newer**. The app uses the X11
platform plugin, so a Wayland session runs it through XWayland. Sound effects are
played by `paplay`, `pw-play` or `aplay`; the `.deb` recommends the packages that
carry them, and without any the app is silent.

**Android/iOS**: CPack packaging is skipped entirely for these targets
([`Packaging.cmake`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/cmake/Packaging.cmake)) —
mobile distribution goes through `androiddeployqt` and an Xcode
archive+export instead ([CI & dependencies](ci.md#signed-android-release-packaging)
has the full signing setup). The debug builds CI runs on every push are
build-only and unsigned, purely to catch breaks early; a real signed
package only comes out of a tagged release (Android only, for now — see
above). `ios-build` compiles cleanly in CI; see
[CI & dependencies → iOS build fixes](ci.md#ios-build-fixes-all-confirmed-via-real-xcode-ci-runs)
for the Xcode-specific issues that were fixed to get there.

## Presets

Every preset states its build type explicitly:
`<toolchain>-debug` or `<toolchain>-release`, e.g. `windows-msvc-debug`,
`linux-gcc-release`, `linux-clang-debug`, `macos-clang-release`,
`windows-clang-debug`, `android-arm64-v8a-debug`,
`android-arm64-v8a-release`, `ios-debug`, `ios-release`. The Android presets link with 16 KB page alignment
(`-Wl,-z,max-page-size=16384`), which Google Play requires of apps that target API 35 or later. `linux-gcc-coverage` and
`linux-gcc-codeql` are for CI (coverage, and the nightly CodeQL build of the library and tests). The coverage
preset counts atomically (`-fprofile-update=atomic`): the game backend deals rounds on worker threads, and
with plain counters two threads can leave a line with a negative hit count, which `gcovr` refuses to read.
`wasm-release` builds the [web version](web.md).

```sh
cmake --preset windows-msvc-debug
cmake --build --preset windows-msvc-debug
ctest --preset windows-msvc-debug
```

### Finding Qt

`-DCMAKE_PREFIX_PATH=<qt kit>` always wins. Without it, the shared `FindQt6`
module looks, in order, at `COUNTDOWN_QT_ROOT`, `ICL_QT_ROOT` (each a CMake or
environment variable, naming a kit or the folder above the version folders),
`QT_ROOT_DIR`, `QTDIR`, and then the usual install folders such as `C:/Qt` and
`~/Qt`. A `COUNTDOWN_QT_ROOT` or `ICL_QT_ROOT` that holds no kit stops the
configure.

### Mobile builds (Android/iOS)

Android and iOS both cover tablet and phone, portrait and landscape — the
QML shell switches between a desktop-style sidebar and a bottom-tab-bar
layout based on window size, not the OS or device idiom. iOS's build
configuration now matches Android's scope, but — unlike Android — it's
unverified: no Mac is available to actually run it on a simulator or real
device and confirm the layouts render correctly. These presets set
`COUNTDOWN_BUILD_TESTS=OFF`: there's no
way to run a CTest-launched native test executable on Android/iOS without
an emulator/simulator/on-device runner, so `ctest` isn't part of the
mobile flow.

```sh
# Android (arm64-v8a) - needs a Qt-for-Android kit (QT_ANDROID_ROOT below)
# and a desktop Qt kit for cross-build host tools (QT_HOST_PATH).
QT_HOST_PATH=<desktop-qt-root> QT_ANDROID_ROOT=<qt-android-root> \
  cmake --preset android-arm64-v8a-debug -DCMAKE_PREFIX_PATH=<qt-android-root>
cmake --build --preset android-arm64-v8a-debug

# iOS (device) - macOS + Xcode + a Qt-for-iOS kit only; unsigned by default.
cmake --preset ios-debug -DCMAKE_PREFIX_PATH=<qt-ios-root>
cmake --build --preset ios-debug
```

`cpack` doesn't apply to either target — `cmake/Packaging.cmake` skips CPack
entirely for `ANDROID`/`IOS` configures. Real packaging is
[Qt's `androiddeployqt`](https://doc.qt.io/qt-6/android-deploy-qt-tool.html)
(APK/AAB) and Xcode archive + `xcodebuild -exportArchive` (IPA),
respectively — see the `android-release` job in the
[release workflow](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/.github/workflows/release.yml)
for the signed Android pipeline, and [CI & dependencies](ci.md) for the
required signing secrets. There is no iOS release job yet.

Library + tests only, no Qt:

```sh
cmake --preset linux-gcc-debug -DCOUNTDOWN_BUILD_APP=OFF
cmake --build --preset linux-gcc-debug
ctest --preset linux-gcc-debug
```

> Building Qt from source through vcpkg is slow the first time. To iterate
> on just the library and tests, `-DCOUNTDOWN_BUILD_APP=OFF` skips Qt
> entirely.

## Debug builds: sanitizers & hardening

Debug configurations enable, via
[`Sanitizers.cmake`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/cmake/Sanitizers.cmake):

- **AddressSanitizer + UndefinedBehaviorSanitizer** on GCC/Clang
  (`-fsanitize=address,undefined -fno-sanitize-recover=all`),
  **AddressSanitizer** on MSVC (`/fsanitize=address`, with the incompatible
  `/RTC` and incremental linking automatically removed);
- **standard-library assertions** (`_GLIBCXX_ASSERTIONS`).

All of this is gated on `$<CONFIG:Debug>`, so Release builds are
unaffected. Turn it off with `-DCOUNTDOWN_ENABLE_SANITIZERS=OFF`.

Release builds of the library and the app link `icl::hardening`
([`IclHardening.cmake`](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/cmake/icl/IclHardening.cmake)):
stack protection, control-flow protection where the processor has it, `_FORTIFY_SOURCE=3`, and
read-only relocations on Linux and Android. It does not cover Qt, which is a prebuilt kit.
Debug builds leave it out: the sanitizers already check them, and the two together make the Windows tests too slow.

## Packaging

`cpack` builds a redistributable package from an existing build directory.
The Qt app's runtime, plugins, and QML modules are deployed into the
package automatically (via Qt's `qt_generate_deploy_app_script()` — no
manual `windeployqt`/`macdeployqt` step needed):

```sh
cmake --build --preset windows-msvc-release   # or any other release preset
cd build/windows-msvc-release
cpack                                          # writes CountdownSolver-<ver>-<platform>.zip, etc.
```

A plain `ZIP` archive is always produced; platform-native formats are
added when their packaging tool is available: `NSIS` installer on
Windows, `DragNDrop` (`.dmg`) on macOS, `TGZ` + `DEB` (Debian/Ubuntu) +
`RPM` (Fedora/RHEL and other Red Hat–based distros) on Linux — `DEB`
needs `dpkg-deb`, `RPM` needs `rpmbuild`; each is skipped if its tool
isn't on `PATH`.

The Linux packages bundle Qt (`apps/countdownsolver/packaging/linux/InstallApp.cmake` deploys it with
Qt's own script, and removes the plugins that would need dependencies the package
cannot honestly declare). Their dependencies are therefore written by hand in
`apps/countdownsolver/packaging/linux/Packaging.cmake`, not discovered, and
`apps/countdownsolver/packaging/linux/check-depends.sh` fails the release build when the list and the
files disagree. `apps/countdownsolver/packaging/linux/check-package.sh` checks the rest of what the
packages hold, and the release workflow also starts the installed program.

The release is built on the Ubuntu 24.04 runner, with GCC 16 from the toolchain
PPA, so its glibc is 24.04's and the package starts there. The app links
libstdc++ and libgcc statically (`COUNTDOWN_STATIC_LIBSTDCXX`, on in the
`linux-gcc-release` preset), because GCC 16's `<format>` needs a libstdc++ symbol
that 24.04's library does not have. `check-glibc-floor` and
`apps/countdownsolver/packaging/linux/check-libstdcxx-floor.sh` read every program and library in the
package and fail the build if one needs a newer glibc or libstdc++ than Ubuntu
24.04 and Debian 13 carry. The pull request builds run on Ubuntu 26.04 and do not
package.

Released packages are built by the [release workflow](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/.github/workflows/release.yml)
and published with checksums, GPG signatures, an SBOM and build provenance
attestations. [Releasing](releasing.md) describes the process, and
[Security](SECURITY.md#verifying-a-release) says how to verify a download.

## Versioning

The project follows [Semantic Versioning](https://semver.org); the
canonical version is `project(... VERSION x.y.z)` in the top-level
`CMakeLists.txt`.

At **build time** (not just configure time) the version and git
provenance — `git describe`, commit hash, branch, and dirty state — are
stamped into a generated `countdown/version.hpp`. Tag releases as
`vX.Y.Z` so `git describe` produces clean version strings.

The information is surfaced two ways:

```console
$ countdownsolver --version
CountdownSolver 0.2.0
  build:  v0.2.0-beta.1
  commit: 1a2b3c4d...
  branch: main
```

and in the GUI under **Settings → About**.

See [Architecture](architecture.md) for how the source tree is laid out.
