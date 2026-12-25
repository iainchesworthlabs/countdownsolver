# Changelog

All notable changes to this project are documented here. Format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/); this project
follows [Semantic Versioning](https://semver.org).

`release.yml`'s publish job reads the section matching the pushed tag out
of this file verbatim and uses it as the GitHub Release body — write each
entry the way you want it to read as a release: bold-lead bullets
explaining what changed *and why it matters*, grouped under Added/
Fixed/Changed/Known limitations, not a raw PR/commit dump. Include an
`## Artifacts` table by hand if you want one echoed in the release, the
same way v0.1.0-beta.1's entry below does.

## [Unreleased]

## [1.0.0] - 2026-12-25

### Added

- **Daily: one set a day, the same for everyone.** Five rounds (letters, numbers, letters, numbers and a conundrum) made on your device from the date, with a streak of days completed, a result screen and a card to share. The date identifies the set, on the screen and on the card. Each round starts when you say so and its clock keeps running if you close the app. The result goes to the share sheet on phones and tablets and to the clipboard on computers, without any letters, numbers or words in it.

- **A profiler for developers, on iPhone and iPad.** Tap the version in Settings five times to show the Developer card. The profiler is off until you set it to on. Then Tracy, on a computer on the same network, can read timings from the app.

- **A home screen with the four modes.** Opening the app now shows Play, Daily, Host and Solve as cards, with Settings beside them. Solve holds the Numbers, Letters and Conundrum solver screens that used to be the app's main navigation, unchanged. Play, Daily and Host open empty pages until their screens arrive in later updates.

- **Host: a game night for 2 to 8 people on one device.** Enter the players' names, choose a short, full or custom game, and take turns choosing the tiles. Players work on paper and declare what they claim; the host checks each answer, best claim first, and only the best valid answer scores. Conundrums are a buzz-in, the scoreboard is laid out for a wide screen (cast or mirror it to a TV), and the host can accept a word the list does not have or undo a round. A game in progress is saved and can be resumed.

- **Japanese and Simplified Chinese.** Settings offers both as display languages. They translate the interface only; the Letters and Conundrum rounds keep using the English word list. A native speaker has not yet reviewed the wording.

- **Keyboard and screen-reader access.** Every control can be reached with Tab and pressed with Space or Enter, and the control that has keyboard focus shows a teal ring. Each control has a role and a name for screen readers, and empty tiles read as "Empty". Pressing Enter on a focused control now presses that control instead of committing the typed number or solving.

- **Play: rounds against the clock, with coaching.** Choose a difficulty, then play one round of numbers, letters or a conundrum, or a full seven-round game. Each round has a 30-second clock (or 60 seconds, or none, in Settings), and afterwards the solver shows the best answer, how far off you were and how to get there. Rounds count towards your statistics.

- **Reset statistics and history.** Settings can now clear the statistics and Daily history the game keeps on your device, after a confirmation. Your settings and custom word list are not touched.

- **Settings are remembered.** The theme, the minimum word length, the "flag when there is no exact answer" switch and the maximum-results slider are restored when the app starts. The choice between the default and a custom word list is not: it still starts on the default.

- **Sound and haptics.** Entering numbers and letters, mistakes and results now have short sound effects, and
vibrate on phones. Each has its own switch in Settings: sound is off until you turn it on, vibration is on. The
Android app now asks for the vibration permission, which Android grants without prompting.

- **A web version.** Countdown Solver can be built to run in a browser. It has the same games and word lists; a custom `words.txt` is not available there, and Japanese and Chinese text needs a font the web version does not yet include.

### Changed

- **Android 16 target.** The Android app now targets API level 36, the level the CI build already compiles against and the one Google Play asks for on updates. From Android 15 on, an app that targets this level is drawn edge to edge, so the screen insets handled in the safe-area change now apply on Android too. The oldest supported version is still Android 9 (API 28).

- **One application identifier.** Android, macOS and iOS builds now use com.iainchesworthlabs.countdownsolver. On Android a build with the new identifier installs beside an earlier one, as a different app, and starts with no saved settings. Settings on desktop are not affected.

- **New Arabic word list.** The Arabic Letters and Conundrum rounds use a list built from Ayaspell, the Arabic spelling dictionary: about 352,000 words, up from 345. It is a spelling checker's list, so it holds many rare verb and noun forms, and its licence is shown under Settings, Third-party licences.

- **A new app icon.** The icon shows the blocks of the round timer, with the top block knocked off. The browser version shows it in the tab.

- **New controls.** Buttons, tiles, tabs and switches between options are outlined blocks that sink when pressed, and symbols such as backspace are drawn rather than typed, so they show on every device.

- **A new look.** The app takes the Arcade design: warm paper and deep violet themes, square outlined surfaces, bright number tiles and new typefaces (Barlow, with Cairo for Arabic). Animation can be turned off by the operating system's reduced-motion preference.

- **Redesigned screens.** The Numbers, Letters, Conundrum and Settings screens and the navigation are laid out in the new design: a large target, results that arrive as a verdict with its working below, and a side rail or bottom tabs with icons. Settings has a new "Reduce motion" switch.

- **New English word list.** The English Letters and Conundrum rounds use a list built from SCOWL, an openly licensed list with British spellings: about 140,000 words, up from 122,000. It adds everyday words the old list lacked, such as "all", "eat" and "up", drops many obscure ones and leaves out racial slurs, so the answers for some racks differ from before.

- **New French word list.** The French Letters and Conundrum rounds use a list built from Dicollecte, the French spelling dictionary: about 237,000 words, up from 618. It leaves out abbreviations and slurs, and its licence is shown under Settings, Third-party licences.

- **The app now keeps the data the game modes need.** Round clocks, the Daily history and the statistics are saved on the device in their own versioned store, beside the existing settings, which are unchanged. Settings also remembers a round length (30 seconds, 60 seconds or no clock) and a difficulty, ready for the game modes.

- **New German word list.** The German Letters and Conundrum rounds use a list built from enz/german-wordlist, a word list made for word games: about 211,000 words, up from 380. It leaves out names, abbreviations and slurs, and its licence is shown under Settings, Third-party licences.

- **New Hebrew word list.** The Hebrew Letters and Conundrum rounds use a list built from Hspell, the Hebrew spell checker: about 434,000 word forms, up from 324. It follows the spelling before the Academy's 2017 rules (so it has אימא, not אמא), leaves out abbreviations, names and slurs, and its licence is shown under Settings, Third-party licences.

- **An iPhone no longer turns the app upside down.** The app still turns to portrait and to both landscape positions. An
iPad can use all four.

- **The Linux packages carry their own Qt.** The .deb, .rpm and .tar.gz no longer need a Qt installed on the system, so they install on Ubuntu 24.04 and Debian 13, not only on systems that ship a recent Qt. They add a launcher in the application menu with an icon, and software-centre metadata.

- **Numbers follow the app's language.** Numbers in the interface, such as the word count, use the display language's conventions instead of the operating system's: 122,160 in English, 122.160 in German, and Arabic-Indic digits in Arabic. The licences dialog is translated, and its title now reads "Third-party licences".

- **The round timer is above the tiles on a phone.** When you hold a phone upright, the timer goes across the top of
the round, and the tiles use the full width of the screen.

- **Built with Qt 6.12.** Every platform now uses Qt 6.12 instead of 6.8.

- **Releases are checksummed, signed and attested.** Each release carries SHA-512 sums with a GPG signature, a software bill of materials and build provenance, and `SECURITY.md` shows how to check them. Windows and macOS packages are named `-unsigned` until a signing certificate is in use.

- **The text of the app and its pages is simpler.** Labels, messages, help, the website and the store text now use the
writing rules and the approved words of ASD-STE100 Simplified Technical English, apart from the names of the game and
the interface.

- **Solve gains every solution, difficulty ratings and a word check.** The Numbers, Letters and Conundrum solver screens now live under Solve. Numbers can list every distinct solution, shortest first, and show any one's working a step at a time; each kind of round shows a difficulty rating; Letters can check a particular word and say why it does not count; and a conundrum's answer stays hidden until you ask for it, including a random one.

- **New Spanish word list.** The Spanish Letters and Conundrum rounds use a list built from RLA-ES, the open Spanish spelling dictionary: about 269,000 words, up from 432. It leaves out abbreviations, verbs with pronouns attached (*hacerlo*) and slurs, and its licence is shown under Settings, Third-party licences.

- **About says the app is unofficial, and links to the privacy and support pages.** Settings, About now states that Countdown Solver is not affiliated with the television programme, and has links to the privacy policy and the support page. The third-party licences screen now carries the licence text and copyright of each typeface, the app's own licence with a link to its source, and Qt's copyright, licence and a link to its source code.

- **urllib3 2.8.0 for the Qt installer.** The pinned `urllib3` in the CI Qt installer requirements moves from 2.7.0 to 2.8.0, which fixes three advisories (CVE-2026-97687, CVE-2026-97688 and CVE-2026-97689). It is used only by the CI tooling that downloads Qt and does not ship in the app.

- **New Yiddish word list.** The Yiddish Letters and Conundrum rounds use a list built from the YIVO Yiddish spell checker: about 46,500 words, up from 175. It follows the YIVO spelling, so words written in other spellings are not accepted, and its licence is shown under Settings, Third-party licences.

### Removed

- **The ad-hoc iOS install is withdrawn.** Releases no longer carry an iOS package or an install page. iOS testing will go through TestFlight.

### Fixed

- **Three labels are no longer cut off.** The Daily streak, the title of the Daily result card and the title of a Host
round on a phone now fit their space in every language.

- **The Daily card shows all of its text.** The last line of the card was cut off on the home screen of a phone and at
the top of the Daily screen. The cards now grow to fit their text in every language.

- **The Daily result gives the answer to the conundrum.** The answer of a round also stays on the screen when you go to a different screen and come back.

- **The Daily set uses its own word list.** The app checked Daily answers against the list in use, so correct answers could score no points if you had a custom word list, or if you changed the language after you started the set. The app now uses the bundled list that made the set. Japanese and Simplified Chinese now get the same set as English, and a set that you start before midnight can be finished after midnight.

- **English counts read correctly.** The app writes "1 point" and "2 points", not "point(s)".

- **The tiles of a Host round fill the screen.** The tiles stayed at their smallest size on every screen. They now use the
full width.

- **The app fills the iPhone screen.** The tab bar now runs to the bottom of the screen instead of stopping above the home indicator, and the content runs under the status bar while staying clear of it. Android gets the same, which its newer target level draws edge to edge anyway.

- **The on-screen keyboard fits narrow screens.** In the Letters and Conundrum games the keys now narrow to fit the keyboard on a phone or a small tablet, so the right-hand keys (P, L and M, for example) are no longer cut off.

- **Solve stays on screen in the Letters and Conundrum games on a phone.** Held upright, these screens now keep Random, Backspace, Clear and Solve below the letter tiles and the keyboard, which scroll when the window is short, so Solve no longer rolls off the bottom on a small phone. Switching between Input and Results no longer moves the card.

- **Licence text from the keyboard.** In **Third-party licences**, **Tab** now reaches the word list's licence text, and the arrow keys, **Page Up**, **Page Down**, **Home** and **End** scroll it. The line under the dialog's title now says it covers fonts and data as well as libraries.

- **Solve stays on screen in the Numbers game on a phone.** Held upright, the Numbers screen now keeps Random game, Backspace, Clear and Solve below the number and target cards, which scroll when the window is short, so Solve no longer rolls off the bottom. The cards sit closer together on a phone so that the whole screen fits on an iPhone 17.

- **The screens fit a phone better.** The home screen shows all four modes on a 6.3-inch iPhone, and you do not have to scroll. In Solve, the target and its keys are no longer cut off, and they have no box around them.

- **The app keeps clear of the status bar and the home indicator.** On an iPhone or iPad, and on an Android phone or tablet, the title is no longer drawn under the status bar or the notch, and the tab bar keeps its tabs above the home indicator while its background still reaches the bottom edge. A phone held sideways also keeps the content clear of the camera cut-out.

- **The Settings page fits narrow screens.** On a phone or a small tablet the setting names and their descriptions wrap instead of running off the card, the controls no longer cover their labels (held sideways on a phone, and on an iPad mini), and the page lines up with the heading above it.

- **The GitHub link in Settings.** "View on GitHub" now opens the repository at its current address, under the iainchesworthlabs organisation, instead of the address from before it moved.

- **The web version shows Japanese and Chinese.** The characters did not show in a browser. The web version now has its
own fonts for the two languages.

- **Word lengths in other languages.** In French, German, Spanish, Arabic, Hebrew and Yiddish, the Letters screen counted every accented or non-Latin letter as two when it grouped words by length and picked the longest. A four-letter Arabic word was listed as an eight-letter one. Lengths now count letters, the same way the solver does.

### Security

- **The builds have more protection against memory errors.** The app is compiled with stack protection and other hardening
options.

## [0.3.0-beta.4] - 2026-07-17

v0.3.0-beta.3's device check confirmed the icon/label fix but not the
layout fix — same black bars, same clipping, now visibly poor scaling
too. That ruled out the previous theory (`Screen.width`/`height`
fighting `FullScreen` visibility) and pointed at something upstream of
Qt/QML entirely.

### Fixed

- **The real cause of the broken layout: no launch screen.** Without one
  (no `UILaunchStoryboardName`/`UILaunchScreen` key — a known gap flagged
  in `Info.plist.in`'s own comments since it was first written), iOS
  treats the app as pre-iOS-8 and runs it in a fixed legacy point size
  (the original iPhone's 320x480), then scales/letterboxes that up to the
  real screen entirely at the UIKit level, before the app's own window is
  ever handed control — which is why v0.3.0-beta.3's QML-side width/
  height fix had no visible effect. Added an empty `UILaunchScreen` dict,
  Apple's modern (iOS 14+) plist-only launch screen declaration; no
  storyboard file needed.

## [0.3.0-beta.3] - 2026-07-17

The first release actually installed and driven on a physical iOS device —
every prior 0.3.0 tag only had CI's unsigned build-only check, or a
docs-only fix, to go on. That surfaced two real bugs, both fixed here,
alongside a docs-only fix landed on `main` since v0.3.0-beta.2 but never
folded into a tagged release. Still tagged **beta**: the two device bugs
below haven't been re-verified on hardware yet, which is exactly what
this release is for.

### Fixed

- **The iOS install link in release notes was never actually clickable.**
  GitHub's release-notes markdown renderer sanitizes link `href`s to a
  fixed scheme allowlist and silently strips any `<a>` using an
  unrecognized scheme like `itms-services://`, leaving plain unclickable
  text — confirmed by rendering `v0.3.0-beta.2`'s own release body through
  GitHub's markdown API. Release notes now link to a small
  `docs/install-ios.html` page (hosted on GitHub Pages, not subject to
  that sanitizer) that builds the real `itms-services://` link
  client-side from a `?tag=` query parameter instead.
- **Broken layout on a physical device — black bars top/bottom or
  left/right, with content clipped on the opposite edge, in every
  orientation.** `Main.qml` bound the window's `width`/`height` to
  `Screen.width`/`Screen.height` while also setting `visibility:
  FullScreen` — the two fight, since `Screen.width`/`height` don't
  reliably track live orientation on iOS. QML ended up painting content
  into a stale, pre-rotation-sized region while the OS scanned out the
  real (larger) surface, leaving the uncovered remainder black; which
  edges were affected swapped with orientation. `width`/`height` are now
  left unset on mobile, so `FullScreen` alone owns the window's actual
  geometry.
- **Blank home-screen icon and a raw `countdownsolver` label instead of
  "Countdown Solver".** `MACOSX_BUNDLE_BUNDLE_NAME` was never set, so
  CMake defaulted the display name to the bare target name, and no iOS
  app-icon asset catalog existed anywhere in the project — Xcode fell
  back to its own blank placeholder icon. Added
  `CFBundleDisplayName`/`MACOSX_BUNDLE_BUNDLE_NAME` and a proper
  `AppIcon.appiconset` (generated from the existing in-app icon artwork)
  wired in via `CFBundleIconName`.

## [0.3.0-beta.2] - 2026-07-16

No functional or build changes from v0.3.0-beta.1 — this release exists
solely to ship working install links for the mobile builds that release
already signed. Tagged as a **beta** to match v0.3.0-beta.1's own
still-open item, called out below.

### Added

- **Working install links, straight from the GitHub Release.** `ios-release`
  now also generates `manifest.plist`, the property list Safari's
  `itms-services://` OTA-install trigger requires (a bare `.ipa` link can't
  be installed directly, unlike a sideloaded Android APK). `publish` then
  appends an `## Install` section to each release body with a direct
  Android APK download link and an `itms-services://` iOS install link —
  tappable straight from a phone's browser on the Release page, no manual
  URL construction needed. The iOS link only ever works on a device whose
  UDID is already registered in the signing provisioning profile.
- **A new [Installing](https://iainchesworth.github.io/CountdownSolver/installing/)
  docs page**, covering both mobile install flows end-to-end: the Android
  "install unknown apps" permission, the iOS ad-hoc/UDID-registration
  constraint, the OTA-manifest mechanics, and how to verify a download's
  checksums/attestations.

### Known limitations

- **iOS has not been verified on a real device or simulator.** Unchanged
  from v0.3.0-beta.1 — no Mac has been available during development to
  actually run it.

## Artifacts

Checksummed, with build-provenance attestations and cosign-signed
manifests:

| Platform | Files |
|---|---|
| Windows | `CountdownSolver-0.3.0-win64.zip` |
| macOS | `CountdownSolver-0.3.0-Darwin.dmg` · `CountdownSolver-0.3.0-Darwin.zip` |
| Linux | `CountdownSolver-0.3.0-Linux.deb` · `.rpm` · `.tar.gz` · `.zip` |
| Android | `CountdownSolver-android-arm64-v8a.apk` · `.aab` |
| iOS | `CountdownSolver-ios-adhoc.ipa` (ad-hoc signed; sideload only) · `manifest.plist` (OTA install manifest) |
| Provenance | `sha256sum -c SHA256SUMS`; `gh attestation verify <file> --repo iainchesworth/CountdownSolver`; `cosign verify-blob --bundle SHA256SUMS.sigstore.json` |

## [0.3.0-beta.1] - 2026-07-16

iOS now matches Android's device coverage, and the release pipeline picked
up a round of supply-chain hardening. Tagged as a **beta** for one
specific reason, called out below — everything else here is
release-quality.

### Added

- **Fuzzing coverage for the solver.** Three libFuzzer harnesses (UTF-8
  decoding, the letters game's rack validation/solving, the numbers game's
  solver) now run under ClusterFuzzLite on every PR, daily as a batch job
  building a corpus, and with mandatory corpus pruning — closing the gap
  that had OpenSSF Scorecard's Fuzzing check failing (it only recognises
  OSS-Fuzz, ClusterFuzzLite, or language-specific property-testing tools,
  none of which C++ had here before).
- **Cosign-signed release manifests.** The combined SHA256SUMS/SHA512SUMS
  checksum manifests are now signed with `cosign sign-blob` (keyless, via
  the same GitHub OIDC identity already used for build provenance) and the
  `.sigstore.json` bundles are uploaded alongside the release — Sigstore
  attestations alone aren't visible to Scorecard's Signed-Releases check,
  since it only looks at downloadable release assets.
- **A committed 14-day initial-response window for vulnerability reports**,
  replacing the previous "no SLA" wording in `SECURITY.md` — required for
  OpenSSF's Best Practices ("CII") Passing tier.
- **A signed iOS release package.** With signing certificates now
  configured, `release.yml` produces an ad-hoc signed IPA
  (`CountdownSolver-ios-adhoc.ipa`) for this release — installable on
  devices registered in the provisioning profile, not yet an App Store
  build.

### Fixed

- **iOS now targets iPhone and all orientations**, matching Android's
  tablet+phone, portrait+landscape scope. `TARGETED_DEVICE_FAMILY` was
  locked to iPad-only and `Info.plist` locked orientation to landscape
  (plus `UIRequiresFullScreen` to stop Split View from bypassing that
  lock) — leftover config from the original tablet-only scope; the QML
  shell's layout logic already keyed off window size, not device idiom,
  so nothing else was blocking it. Unverified on real hardware or a
  simulator (no Mac available); CI only confirms it still compiles.
- iOS code signing is now scoped to the app target instead of applying
  project-wide.
- The iOS `ExportOptions.plist` now maps `provisioningProfiles` for the
  app target explicitly, instead of relying on automatic matching.
- Release-signing secrets are now passed through `env:` in
  `release.yml` rather than interpolated directly into a `run:` block,
  closing a code-injection-via-template-expansion risk flagged by
  `zizmor`.

### Known limitations

- **iOS has not been verified on a real device or simulator.** CI builds
  it (and signs it for release when certificates are configured), but no
  Mac has been available during development to actually run it.
- One UI string (the mobile Input/Results toggle, added last release) has
  a Yiddish translation that hasn't had a native-speaker review yet.

## Artifacts

Checksummed, with build-provenance attestations and cosign-signed
manifests:

| Platform | Files |
|---|---|
| Windows | `CountdownSolver-0.3.0-win64.zip` |
| macOS | `CountdownSolver-0.3.0-Darwin.dmg` · `CountdownSolver-0.3.0-Darwin.zip` |
| Linux | `CountdownSolver-0.3.0-Linux.deb` · `.rpm` · `.tar.gz` · `.zip` |
| Android | `CountdownSolver-android-arm64-v8a.apk` · `.aab` |
| iOS | `CountdownSolver-ios-adhoc.ipa` (ad-hoc signed; sideload only) |
| Provenance | `sha256sum -c SHA256SUMS`; `gh attestation verify <file> --repo iainchesworth/CountdownSolver`; `cosign verify-blob --bundle SHA256SUMS.sigstore.json` |

## [0.2.0-beta.1] - 2026-07-16

Countdown Solver now runs natively on mobile, not just desktop. Tagged as a
**beta** for one specific reason, called out below — everything else here
is release-quality.

### Added

- **Android and iOS mobile support.** The same C++ solver and Qt Quick UI
  that power the desktop app now build and run as native mobile apps.
  Android covers **tablet and phone, portrait and landscape** — a bottom
  tab bar replaces the desktop sidebar on those form factors, with
  layouts purpose-built for each screen size rather than a shrunk-down
  desktop view. iOS is tablet-only and landscape-only for now (see
  *Known limitations*).
- **Bundled IBM Plex Sans/Mono fonts.** The app no longer assumes these
  are system-installed, so type renders identically across every
  platform — this matters most on mobile, where the fonts are never
  preinstalled.
- **Expanded documentation**: an architecture diagram, an FAQ, a
  translation guide, and Android/iOS platform docs, plus issue/PR
  templates and CODEOWNERS for the repo itself.

### Fixed

- RTL solution-step cards (Arabic, Hebrew) no longer sit flush against
  the left edge.
- The backspace glyph (U+232B) has been replaced — it isn't present in
  IBM Plex Sans or Mono at all, so it rendered as a blank box.
- A round of Android/iOS build and packaging bugs found on the first
  real CI runs for those platforms: signed-APK packaging, the release
  workflow's secrets gate, a dropdown indicator rendering as a tofu box
  on Android, and several Xcode/CMake issues specific to cross-compiling
  for iOS.

### Known limitations

- **iOS has not been verified on a real device or simulator.** CI builds
  it (and signs it for release when certificates are configured), but no
  Mac has been available during development to actually run it. iOS also
  stays tablet-only and landscape-only in this release — extending it to
  phone and portrait, the way Android now works, needs someone who can
  verify it on real hardware first.
- One new UI string (the mobile Input/Results toggle) has a Yiddish
  translation that hasn't had a native-speaker review yet.

## Artifacts

Checksummed, with build-provenance attestations:

| Platform | Files |
|---|---|
| Windows | `CountdownSolver-0.2.0-win64.zip` |
| macOS | `CountdownSolver-0.2.0-Darwin.dmg` · `CountdownSolver-0.2.0-Darwin.zip` |
| Linux | `CountdownSolver-0.2.0-Linux.deb` · `.rpm` · `.tar.gz` · `.zip` |
| Android | `CountdownSolver-android-arm64-v8a.apk` · `.aab` |
| Provenance | `sha256sum -c SHA256SUMS`; `gh attestation verify <file> --repo iainchesworth/CountdownSolver` |

## [0.1.0-beta.1] - 2026-07-14

The first tagged release of CountdownSolver, a native Countdown (Letters,
Numbers, Conundrum) solver with a Qt6 desktop app. Tagged as a **beta**
for one specific reason, called out below — everything else here is
release-quality.

### Known limitations

- **Non-English gameplay isn't wired end-to-end yet.** Settings lets you
  switch the display language to **French, German, Spanish, Arabic,
  Hebrew, or Yiddish**, and the UI chrome — menus, buttons, Settings
  itself — translates correctly, including right-to-left layout for
  Arabic and Hebrew. But the Letters/Numbers/Conundrum rounds and the
  solver's dictionary are only fully wired for **English** so far —
  switching languages changes the UI, not yet the game. Closing this gap
  is the target for the next release.

### Added

- **Solver engine.** A C++23 library solving all three Countdown round
  types — Letters, Numbers, Conundrum — generalized beyond a hardcoded
  26-letter English alphabet so other scripts can plug in (the
  groundwork for the multilingual work above).
- **Qt6 desktop app.** Native UI for all three game types, with
  **light**, **dark**, and **system** (follows the OS setting) theming.
- **Multilingual UI infrastructure.** A language picker covering 6
  languages beyond English, RTL layout support, and a CI check that
  fails the build if any UI string is added or changed without a
  finished translation in every language.
- **Security-hardened build pipeline.** CodeQL, dependency-review,
  OSV-Scanner, and OpenSSF Scorecard all gate every PR; every release
  package carries a Sigstore build-provenance attestation.

## Artifacts

Checksummed, with build-provenance attestations:

| Platform | Files |
|---|---|
| Windows | `CountdownSolver-0.1.0-win64.zip` |
| macOS | `CountdownSolver-0.1.0-Darwin.dmg` · `CountdownSolver-0.1.0-Darwin.zip` |
| Linux | `CountdownSolver-0.1.0-Linux.deb` · `.rpm` · `.tar.gz` · `.zip` |
| Provenance | `sha256sum -c SHA256SUMS`; `gh attestation verify <file> --repo iainchesworth/CountdownSolver` |
