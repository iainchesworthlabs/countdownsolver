# App Store listing

Everything to paste into App Store Connect for the first release, with the reasons for each questionnaire answer.
English only. Each block after a `store-field` comment follows the [writing style](../writing-style.md), and `python3
tools/ci/check_ste.py` checks its words and its length (`--counts` prints the lengths). Checked against Apple's pages on
2026-12-12; the lines marked **verify** are checked again on the day of submission, because Apple changes these forms
often. Wording about what the app does follows the [product specification](../product/spec.md); read it against the
finished build before pasting.

| Item | Value |
|---|---|
| App record | "Countdown Solver", Apple ID 6828324666, read on 2026-12-23 |
| Store page | <https://apps.apple.com/app/id6828324666>, version 1.0.0 on sale since 2026-12-29 |
| Bundle identifier | `com.iainchesworthlabs.countdownsolver` |
| SKU | `com.iainchesworthlabs.countdownsolver` |
| Primary language | English (Australia) |
| Price | Free, no in-app purchases, no ads |
| Devices | iPhone and iPad |

## Name, subtitle and text

The name on the Home Screen stays "Countdown Solver" (`CFBundleDisplayName`). App Store Connect accepted the
same name for the record. See [name and licences](name-and-licences.md) for the risk in the word "Countdown".

**Name** (30 characters at most)

<!-- store-field: name -->
```text
Countdown Solver
```

**Subtitle** (30)

<!-- store-field: subtitle -->
```text
Number and word puzzles
```

**Promotional text** (170; can be changed at any time without a new build)

<!-- store-field: promotional-text -->
```text
Play a timed numbers or letters round. Then see the best answer that the solver found. There is a new Daily puzzle each day. Free, no ads, no account.
```

**Description** (4,000)

<!-- store-field: description -->
```text
Countdown Solver is a free word and number puzzle game that includes a solver. Play a round with a timer. Then see the best answer and how to make it.

PLAY
Deal a round of numbers or letters, or a nine-letter conundrum. You have 30 seconds. When the time is up, the solver shows the best answer. It also shows how near your answer was, and each step of the working.

DAILY
There is one set of puzzles each day. All players of the same language get the same set. Your device makes the set from the date. Keep your streak and share your result with friends.

HOST
Use a tablet or a computer as the board for a game with friends. It deals the tiles, operates the timer, checks the answer of each player and keeps the scores.

SOLVE
Do you have a numbers puzzle or a rack of letters that you cannot solve? Type it. The solver shows all the solutions, the steps and the difficulty of the puzzle.

FREE AND PRIVATE
There are no ads, no accounts, no purchases and no tracking. The app collects no data and operates without a connection. Your settings and scores stay on your device.

LANGUAGES
You can use the app in English, French, German, Spanish, Arabic, Hebrew, Yiddish, Japanese and Simplified Chinese.

Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown, its broadcaster or its producers.

Privacy: https://iainchesworthlabs.com/countdownsolver/privacy/
Support: https://iainchesworthlabs.com/countdownsolver/support/
```

!!! note "Words to keep out"
    Do not add "official", "as seen on TV", the programme's name outside the statement above, the names of its presenters, or
    the name of its segments to any field (guidelines 2.3.7, 4.1(c), 5.2.1). The statement above is the only place the
    programme is named.

**Keywords** (100 bytes at most, comma-separated, no spaces; this is 93)

<!-- store-field: keywords -->
```text
anagram,arithmetic,brain,daily,letters,maths,numbers,puzzle,solver,spelling,word,game,trainer
```

**What's New** (4,000; for 1.0 it is the first release's text)

<!-- store-field: whats-new -->
```text
This is the first release. Play numbers and letters rounds with a timer, and play the Daily puzzle. Host a game for your friends, or use the solver on a puzzle of your own. The app is free, has no ads and no accounts, and collects no data.
```

**Copyright**

```text
2026 Iain Chesworth
```

## Categories

| Field | Value | Why |
|---|---|---|
| Primary | Games, subcategory Word | Letters and conundrum rounds are word play. |
| Secondary | Games, subcategory Puzzle | The numbers rounds. |

Not the Kids category: the app is for everyone, and the Kids category brings extra rules (no external links without a parental
gate) that this app does not need.

## URLs

| Field | Value |
|---|---|
| Support URL | `https://iainchesworthlabs.com/countdownsolver/support/` |
| Marketing URL | `https://iainchesworthlabs.com/countdownsolver/` |
| Privacy Policy URL | `https://iainchesworthlabs.com/countdownsolver/privacy/` |

These pages publish from `docs/` when the site is released (see [releasing](../releasing.md#the-website)). Open all three in a
private window before submitting. Guideline 5.1.1 also wants the privacy policy reachable inside the app: see
[what the app must add](name-and-licences.md#what-the-app-must-add-for-review).

## App Review information

| Field | Value |
|---|---|
| Sign-in required | No. There are no accounts. |
| Contact | The owner's name, phone and e-mail (owner enters them). |

**Notes for the reviewer**

<!-- store-field: review-notes -->
```text
Countdown Solver is a free word and number puzzle game. It has no accounts, no ads, no purchases and no network access of its own. A login or a test account is not necessary.

The app has four modes:
- Play: a round with a timer. Then the solver shows the best answer.
- Daily: one set of rounds each day. The device makes the set from the date.
- Host: a board and a scoreboard for 2 to 8 players in the same room.
- Solve: type a puzzle and read all the solutions.

The app has a profiler for its developers, and it is off. To see it, open Settings and tap the version five times. If you set Profiling to on, iOS asks to use the local network, because the profiler sends timings to a computer on the same network. It does not use the internet. The app operates the same without this permission.

The app is unofficial and says so on its About screen. It uses no name, logo, music, clock or image from a television programme. The English word list comes from SCOWL, an open list. To read its licence, open Settings, About, Third-party licences.
```

## Age rating

Apple's questionnaire has new questions and five ratings (4+, 9+, 13+, 16+, 18+) since 2025. All answers are None or No, which
gives **4+**.

| Question group | Answer | Reason |
|---|---|---|
| Violent themes, cartoon or realistic violence, weapons | None | A number and word game. |
| Sexual content, nudity | None | |
| Profanity or crude humour | None | The English list drops slurs (`tools/build_word_list.py`). The app shows only words the player's rack spells, never a list to browse. If a reviewer disagrees the rating would be 9+; accept it. |
| Horror, fear themes | None | |
| Alcohol, tobacco, drugs | None | |
| Simulated gambling, contests | None | Scores are for fun; no prizes. |
| Medical or wellness topics | None | |
| In-app controls: parental controls, age assurance | No | |
| Unrestricted web access | No | Links open in the system browser only when chosen. |
| User-generated content, messaging, chat | No | |
| Capabilities: location, shared location, dating | No | The app uses no location. |

**verify** Apple added two descriptors, Shared Location and Dating and Relationships, on 16 November 2026, to be answered by
12 January 2027. Answer No to both.

## App Privacy

Answer **"No, we do not collect data from this app"**. The label then reads "Data Not Collected".

Reasons: the app has no accounts, analytics, advertising, crash reporting or server and makes no network request of its own.
Settings and scores stay in the app's storage on the device. Sharing a Daily result uses the system share sheet and sends what
the player sees to where they choose, which is not collection by the developer. The profiler (see [profiling](../profiling.md)) is off until a person starts it, and
sends timings only to a computer on the same network. In version 1.0.0 that computer can also read some files of the app
([privacy page](../privacy.md)). Nothing goes to the developer in either case, so the answer does not change. Apple's "tracking" answer is also no.

A Privacy Policy URL is still required (above).

## Export compliance

`ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, so App Store Connect does not ask on each build. The reasoning:
the app's own code has no cryptography, and its only network connection is the profiler's, on the local network and not
encrypted. Any encryption in the operating system's libraries
is exempt. No French declaration or Encryption Registration is needed. If a later version adds a network feature, review
this before shipping it.

## Privacy manifest

`PrivacyInfo.xcprivacy` ships in the app bundle (added by the release automation). It declares no tracking and no collected
data, and the four required-reason categories Qt's static build can hit: User Defaults `CA92.1`, File Timestamp `C617.1`,
System Boot Time `35F9.1` and Disk Space `E174.1`. Apple rejects an upload that misses a category (ITMS-91053), and the upload
validation in the release run reports it. Reason codes come from Apple's documentation of required-reason APIs; re-check them
if the upload complains.

## Assets for package H

| Asset | Exact size | Notes |
|---|---|---|
| App icon | 1024 x 1024 px PNG, sRGB, no transparency, no rounded corners | Done: `platform/ios/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png`. |
| iPhone screenshots | 1290 x 2796 px or 1320 x 2868 px (6.7" or 6.9"), portrait; 3 to 10 | Required. Apple scales them to smaller iPhones. Use one of the two sizes for all. **verify** the accepted sizes in App Store Connect. |
| iPad screenshots | 2064 x 2752 px or 2048 x 2732 px (13"), portrait; 3 to 10 | Required, because the app runs on iPad. |
| App preview video (optional) | iPhone 886 x 1920 px; iPad 1200 x 1600 px; 15 to 30 s, H.264 or ProRes, at most 30 fps, 500 MB | Up to 3 per size; shows the app only. |
| Launch screen | Plain background (`UILaunchScreen` in `Info.plist`) | |

Screenshots: PNG or JPEG, no alpha, no device frames needed. Each shows the real app. Suggested set, in order: Play (numbers
round), Play (letters round), the solver's answer after a round, Daily with the streak, Host, Solve. A caption line on each
is allowed but must not name the programme. No screenshot may show a clock face resembling the programme's.

## Later languages

App Store Connect takes a localisation per language. The app is translated into French, German, Spanish, Arabic, Hebrew,
Yiddish, Japanese and Simplified Chinese already. Translate the fields above and add them after 1.0, and only after a
native speaker has read them (Yiddish has none yet).
