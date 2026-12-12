# Google Play listing

Everything to paste into Play Console for the first release. It records the differences from the [App Store text](app-store.md),
so read that page first. English only. Checked against Google's pages on 2026-12-12; **verify** marks what is checked again at
submission.

| Item | Value |
|---|---|
| App name | Countdown Solver |
| Package name | `com.iainchesworthlabs.countdownsolver` (fixed by the first upload) |
| Default language | English (United Kingdom) |
| App or game | Game |
| Free or paid | Free (this cannot be changed to paid later) |
| Contains ads | No |

## Listing text

**App name** (30)

```text
Countdown Solver
```

**Short description** (80)

```text
Free word and number puzzles: play, take the daily challenge, or solve any round.
```

**Full description** (4,000)

```text
Countdown Solver is a free word and number puzzle game with a built-in solver. Play a round against the clock, then see the best answer and how to reach it.

PLAY
Deal a numbers, letters or nine-letter round and race a 30-second clock. When time is up the solver shows what it found: the best answer, how close you came and the working, step by step.

DAILY
One puzzle set a day, the same for everyone, made on your device from the date. Keep your streak and share your result with friends.

HOST
Turn a tablet or a phone into the game board for a game night. It deals the tiles, runs the clock, checks each player's answer and keeps score.

SOLVE
Stuck on a numbers puzzle or a rack of letters? Type it in and read every solution, a difficulty rating and the working.

NO STRINGS
Free. No ads, no accounts, no purchases and no tracking. The app collects nothing and works without a connection. Your settings and scores stay on your device.

LANGUAGES
English, French, German, Spanish, Arabic, Hebrew, Yiddish, Japanese and Simplified Chinese.

Countdown Solver is an unofficial app. It is not affiliated with or endorsed by the television programme Countdown, its broadcaster or its producers.

Privacy: https://iainchesworthlabs.com/countdownsolver/privacy/
Support: https://iainchesworthlabs.com/countdownsolver/support/
```

Play's policy against metadata that suggests another brand applies here as it does on Apple: do not add the programme's name
outside the statement, and no "official". Also keep out repeated keywords ("word word word"): Play treats that as spam.

## Store settings

| Field | Value |
|---|---|
| Category | Game, Word |
| Tags | Word, Puzzle, Trivia (choose the closest three that Play offers) |
| Contact e-mail | `support@iainchesworthlabs.com` |
| Website | `https://iainchesworthlabs.com/countdownsolver/` |
| Privacy policy | `https://iainchesworthlabs.com/countdownsolver/privacy/` (public, HTTPS, not a PDF) |

## App content declarations

| Declaration | Answer | Reason |
|---|---|---|
| Privacy policy | The URL above | Required for every app. |
| Ads | No, the app contains no ads | |
| App access | All functionality is available without special access | No accounts. |
| Content rating (IARC) | See below | |
| Target audience | 13 and over is the safe choice; 5 and over is allowed if the owner wants families to find it, but that adds the Families policy | **Owner decides.** Choosing any audience under 13 adds obligations (the Families policy, ad and SDK rules). The app meets them, since it has no ads or SDKs, but it also means a review of everything. Recommended: 13+ at launch. |
| News app | No | |
| Government app | No | |
| Financial features | None | |
| Health features | None | |
| Data safety | See below | |
| Advertising ID | The app does not use it (the manifest has no `AD_ID` permission) | **verify** the question appears for API 33+ targets. |

### Content rating

Answer the IARC questionnaire (category "Game") with No to violence, blood, sexual content, profanity, controlled substances,
gambling, user interaction, location sharing and digital purchases. Expect "Everyone" (PEGI 3, USK 0, ESRB Everyone).
The questions are shown in Play Console only; **verify** each is No when you answer.

### Data safety

| Question | Answer |
|---|---|
| Does your app collect or share any of the required user data types? | No |
| Is all of the user data collected by your app encrypted in transit? | Not applicable (nothing is collected) |
| Do you provide a way for users to request that their data is deleted? | Not applicable |

Reasons are the same as on the App Store: no account, no analytics, no ads, no crash reporting, no network request of the
app's own. The one permission, `VIBRATE`, is a normal permission for haptic feedback and collects nothing. Settings and scores
stay on the device; Android's own backup may copy them, which is the operating system's feature (the privacy page says so).

## Technical requirements the build must meet

| Requirement | State |
|---|---|
| Upload an Android App Bundle (`.aab`) signed with the project's upload key; Play App Signing holds the app signing key | `release.yml` builds it. The owner enrols in Play App Signing when creating the first release. |
| Target API 36 for new apps (from 31 August 2026) | Set by `QT_ANDROID_TARGET_SDK_VERSION 36`. |
| 64-bit native code (arm64-v8a) | Built. |
| 16 KB page-size support for native libraries (required for updates from 1 February 2027; for apps that target API 35 or later) | The release build links with 16 KB alignment, and a step checks the bundle. See [CI](../ci.md). |
| Unique, increasing `versionCode` | The workflow run number. |

## Closed testing before production

Google requires a **personal** developer account created after 13 November 2023 to run a closed test with at least 12 testers
opted in for 14 days continuously before applying for production access. An **organisation** account is, according to community
guides, exempt; Google's own page names only personal accounts, so check the Play Console "Production access" page for this
account. Steps are in the [release checklist](../release-checklist.md).

## Assets for package H

| Asset | Exact size | Notes |
|---|---|---|
| App icon | 512 x 512 px, 32-bit PNG, up to 1 MB | Play applies the mask; no baked-in shadow. |
| Feature graphic | 1024 x 500 px, PNG or JPEG, no transparency | Shown at the top of the listing. No programme imagery. |
| Phone screenshots | 2 to 8; PNG or JPEG, up to 8 MB each; each side 320 to 3840 px, long side at most twice the short; 9:16 portrait (for example 1080 x 1920) | At least 4 at 1080 px or more across makes the listing eligible for wider promotion. |
| 7-inch and 10-inch tablet screenshots | Up to 8 each, same rules, for example 1200 x 1920 and 1600 x 2560 | Optional; recommended, as the app has tablet layouts. |
| Promo video (optional) | A public YouTube URL | Not age-restricted, no ads. |

## Later languages

Play Console accepts a store listing per language. Translate and add them after 1.0 once a native speaker has checked them.
Play also fills in missing languages with machine translation if the owner allows it; switch that off until reviewed.
