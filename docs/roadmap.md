# Roadmap: from solver to game

Countdown Solver today is a utility: type in a round, read the answer. This roadmap turns it into a free
puzzle game with the solver as its engine, ships it to the stores and the web, and brings the repository in
line with the Iain Chesworth Labs templates.

## Decisions made (owner, 2026-12-11)

| Topic | Decision |
|---|---|
| Concept | Four modes in one app: **Play** (timed rounds, then the solver coaches), **Daily** (one seeded set per day), **Host** (runs a game night for people in the room), **Solve** (the present solver, made deeper). |
| Name | Stays "Countdown Solver". The app uses no show branding, clock likeness, music or imagery, and says it is unofficial. A fallback name is kept ready in case a store objects. |
| Shipping | App Store and Google Play; WebAssembly on the app's page at iainchesworthlabs.com; Windows, macOS and Linux as direct downloads (no desktop stores). |
| Design | Three mocked directions first; the owner picks one before any app code changes. |
| Price | Free. No ads, no accounts, no server of our own. |

## The product in one paragraph

Open the app and play. **Play** deals a numbers, letters or conundrum round, runs a 30-second clock, takes
your answer, and then shows what the solver found: the best answer, how far off you were, and how to get
there. **Daily** is the same set of rounds for everyone on a given date, generated from the date so it needs
no server, with a streak and a result card to share. **Host** turns a tablet, laptop or TV into the game
board for a room: it draws the tiles, runs the clock, checks each player's answer and keeps score. **Solve**
is what the app does now, with every solution, a difficulty rating and step-by-step working.

## Phases

Each work package is one session (Sonnet), which uses subagents for its parallel parts and delivers pull
requests against `develop`. The owner merges. Packages in the same phase do not touch the same files.

### Phase 0: foundations (start now, in parallel)

| # | Package | Delivers |
|---|---|---|
| A | Product specification | `docs/product/spec.md`: modes, rules, scoring, daily seed, saved data, accessibility, languages, platform matrix, non-goals. Lands this roadmap too. |
| B | Design directions | Three clickable mock-ups in `docs/design/directions/` and a comparison page. No app code. |
| C | Template alignment | A gap analysis against `icl-cpp-template`, `.github`, `icl-common-infra` and Heart Boom Maths, then the behaviour-neutral changes as small pull requests. |

### Phase 1: engine and web (after C merges and A is approved)

| # | Package | Delivers |
|---|---|---|
| D | WebAssembly and site | A wasm preset and CI build, `publish-site.yml`, `docs/icl-app.json`, and the page published the way the other games publish theirs. |
| E | Game engine | In the solver library, with tests: round generation, answer checking, scoring, the date-seeded daily set, difficulty rating, all solutions. No Qt. |

### Phase 2: the new app (after the design is chosen and E merges)

| # | Package | Delivers |
|---|---|---|
| F | Design system | The chosen direction as tokens and components in QML: type, colour, tiles, clock, motion, sound, haptics, phone-first layouts. |
| G | Modes | The Play, Daily, Host and Solve screens, saved statistics and streaks, share card, translations refreshed. |

### Phase 3: assets, stores, release

| # | Package | Delivers |
|---|---|---|
| H | Assets | Icon, launch screen, store screenshots for every device size, feature graphic, site imagery, preview video. |
| I | Store readiness | Privacy and support pages, age ratings, listing text (`docs/store/`), App Store and Play upload in `release.yml`, production signing for desktop downloads. |
| J | 1.0 | Beta on devices, fixes, the final tag. |

## Owner gates

1. Approve the product specification (after A).
2. Choose a design direction (after B).
3. Settle the word-list licences for store distribution (before I).
4. Store accounts, secrets, rulesets and repository settings (during C, D and I; agents list what is needed
   and do not change them).
5. Push the release tags.

## Risks

- **The name.** A store may refuse an app named after a television show. Mitigation: original look and
  sound, an "unofficial" line in the listing and the app, and a fallback name decided in advance.
- **Word-list licences.** Not yet confirmed for store distribution in every language.
- **Qt on WebAssembly.** Download size and the on-screen keyboard need checking early in D.
- **Translations.** Eight languages; new text needs review, and Yiddish has no native check yet.
