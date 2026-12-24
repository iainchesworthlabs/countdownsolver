# Questions and answers

**Does the language in Settings change the game, or only the menus?**
For French, German, Spanish, Arabic, Hebrew and Yiddish, it changes the two. Letters and Conundrum use the word list and the
alphabet rules of that language. Japanese and Simplified Chinese change only the text of the app. For more data, see
[How to play → Languages](how-to-play.md#languages).

**The Linux build does not start.**
Run `usr/bin/countdownsolver` from the folder of the package. The Linux packages include Qt, so it is not necessary to
install it. The app must have glibc 2.39 or newer, and the X11 and OpenGL libraries that a desktop usually has. The
`.deb` lists them. See [Building & packaging → Supported platforms](building.md#supported-platforms).

**`apt install` does not accept the `.deb` package.**
The `.deb` must have glibc 2.39 or newer. Ubuntu 24.04, Debian 13 and newer versions have it. If your system has an
earlier version, [build from source](getting-started.md).

**The app does not show my word list.**
Put a file with one word on each line at `<config-dir>/words.txt`. **Settings** shows the full path. Then start the app again,
because it reads the file only when it starts. See
[Getting started → Using your own word list](getting-started.md#using-your-own-word-list).

**Is there an Android or iOS download?**
For Android, each [release](https://github.com/iainchesworthlabs/countdownsolver/releases) from `v0.2.0-beta.1` has a
signed APK and AAB for tablets and phones. The releases do not include an iOS build. Tests on iPhone and iPad will use
TestFlight. See [Building & packaging → Supported platforms](building.md#supported-platforms).

**The CI check "Translations complete" or "Check translations are up to date" shows an error on my pull request.**
You changed or added a string but did not update the `.ts` files, or a translation has the mark "unfinished". See
[Translations](translations.md).

**Where do I report a security vulnerability?**
Do not open a public issue. The [security policy](https://github.com/iainchesworthlabs/countdownsolver/security/policy)
tells you how to send a private report.

**Where do I report other problems?**
Open an [issue](https://github.com/iainchesworthlabs/countdownsolver/issues/new/choose). If you want to change the code, read
[Contributing](CONTRIBUTING.md) first.
