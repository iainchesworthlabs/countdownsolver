# Roadmap

Countdown Solver 1.0.0 is on the [App Store](https://apps.apple.com/app/id6828324666) for iPhone and iPad, on the
[web](https://iainchesworthlabs.com/countdownsolver/app/), and in the
[releases](https://github.com/iainchesworthlabs/countdownsolver/releases) for Windows, macOS and Linux. It is a free
puzzle game with the solver as its engine. [How to play](how-to-play.md) describes it, and the
[changelog](changelog.md) lists what each release changed.

This page says what comes next. Nothing here has a date.

## After 1.0

| Work | State |
|---|---|
| **Android on Google Play** | The largest item. The releases already have a signed `.apk` ([Installing](installing.md#android)). What is left is the developer account, the listing, the upload set-up and, for a personal account, a closed test. The [release checklist](release-checklist.md) has the steps. |
| **Checked translations** | The app has nine languages. Native speakers still have to read the translations. Yiddish is first, because it has had no native check. |
| **Store pages in more languages** | The App Store page is in English only. Each new language waits for a native speaker to read its text. |
| **Screenshots for new iPhone sizes** | Apple asks for a further set from April 2027. |
| **Signed desktop downloads** | The Windows and macOS packages are not signed by the platform yet, so their names end in `-unsigned`. Each file has a GPG signature ([Security](SECURITY.md#verifying-a-release)). |

Leaderboards are possible later. The [specification](product/spec.md#leaderboard-optional-after-10) says what they would
need, and [what 1.0 leaves out](product/spec.md#not-in-10).

## Decisions that stay

| Topic | Decision |
|---|---|
| Concept | Four modes in one app: **Play**, **Daily**, **Host** and **Solve**. |
| Name | "Countdown Solver". The app uses no show branding, clock likeness, music or imagery, and says it is unofficial. |
| Shipping | App Store, then Google Play; the web version at iainchesworthlabs.com; Windows, macOS and Linux as direct downloads (no desktop stores). |
| Design | The Arcade direction, one of the [three that were mocked up](design/directions/index.html). |
| Price | Free. No ads, no accounts, no server of our own. |

## Risks

- **The name.** A store or a rights holder may object to an app named after a television show.
  [Name and licences](store/name-and-licences.md#the-name) has the findings. The search of the trademark registers is
  still to do.
- **Translations.** An error can stay unseen until a native speaker reads the text.
