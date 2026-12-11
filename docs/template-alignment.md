# Alignment with the organisation templates

Countdown Solver was the organisation's first project and is older than its templates. This page lists where it
differs from them, what to do about each difference, and the order to do it in. It was written on 2026-12-11 by
comparing `develop` with:

- [`icl-cpp-template`](https://github.com/iainchesworthlabs/icl-cpp-template) (`354e507`), including its
  `docs/new-project.md`;
- [`icl-common-infra`](https://github.com/iainchesworthlabs/icl-common-infra) at `v0.1.42` (`62629d3`), whose
  [`docs/standard.md`](https://github.com/iainchesworthlabs/icl-common-infra/blob/develop/docs/standard.md) is the
  standard;
- [`heart-boom-maths`](https://github.com/iainchesworthlabs/heart-boom-maths) (`d80cb52`), a released game, and
  [`snapandspell`](https://github.com/iainchesworthlabs/snapandspell) (`e2babf0`);
- the organisation's default community files in [`.github`](https://github.com/iainchesworthlabs/.github).

An earlier pass, recorded in [the migration plan](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/docs/migration.md),
already moved the project into the organisation: branch model, rulesets, merge queue, shared CI jobs, release
workflow, licensing and the vcpkg fork. What follows is what is left.

How to read the tables: **Risk** is the risk of making the change. **Owner** says whether it needs the repository
owner (a setting, ruleset, secret, variable, account or a decision about the product). **PR** is the pull request in
[the plan below](#order-of-pull-requests) that closes it; **D** is the later WebAssembly and site package; **-** is
not planned.

## Kept on purpose

These differ from the template, and the standard allows it. They are not gaps.

| Area | This repository | Why it stays |
|---|---|---|
| Layout | `src/lib`, `src/app`, `tests`, `packaging` instead of `libs/<name>` and `apps/<name>` | Standard D14: a repository with one library and one application may keep `src/lib` and `src/app`. The migration plan records the choice: "The standard's `libs/` and `apps/` layout is not adopted." Moving would change about every path in CMake, the workflows, coverage floors, translation tooling and packaging, for no change in what is built. Reversing it is the owner's call. |
| Code format and names | Own `.clang-format` (Google-based, 100 columns) and `.clang-tidy` | Standard D9: a repository with established conventions keeps them. |
| CMake version range | `cmake_minimum_required(VERSION 3.28...4.3)` | Standard 4.1: existing repositories keep their range until touched. |
| Preset names | `<os>-<compiler>-<type>` | Chosen in the migration plan; docs, workflows and `AGENTS.md` name them. |
| Sanitizers | `cmake/Sanitizers.cmake`, on in every Debug build | Standard 6.3 allows no separate sanitizer preset when every Debug preset carries them. The shared module is opt-in, so switching would silently turn them off. |
| Packaging | `cmake/Packaging.cmake` and `packaging/linux/` (zip, tar.gz, deb, rpm, installer, disk image) | The shared `IclQtApp` install would move the Linux layout, drop Qt's own translations and override the iOS build number. |
| Release workflow | Own `release.yml` on the shared `release-publish.yml`, with a preflight job and an Android job | Ahead of the template's. |
| Mobile build checks | `android-build` and `ios-build` are jobs of `ci.yml`, covered by `CI Status` | Stricter than the games, where they are separate and not required. |
| Languages | Arabic as a ninth language | Standard D3. |
| Coverage | Per-component floors | Standard D6, the ratchet for migrated code. |
| Android signing | Repository secrets | Standard section 17: a repository secret overrides the organisation's. |
| Community files | Own `CONTRIBUTING`, `SECURITY`, `CODE_OF_CONDUCT` and issue forms | Standard 12.5: override when needed. Each holds things the organisation default lacks: build presets and naming, the signing key fingerprint, a working contact route, the platform list. The organisation's `SECURITY` and code of conduct still have `TODO(owner)` placeholders. |
| Workflows the template lacks | `cache-hygiene`, ClusterFuzzLite, `osv-scanner`, `scorecard` | Extra checks; nothing replaces them. |

## Gaps

### CI and workflows

| Area | Template or standard | Here | What to do | Risk | Owner | PR |
|---|---|---|---|---|---|---|
| Shared infra pin | Newest tag (standard 12.3), `v0.1.42` | `v0.1.19` | Already open: [#176](https://github.com/iainchesworthlabs/countdownsolver/pull/176) | Medium | Merge it | #176 |
| Dependabot grouping | Minor and patch grouped, majors apart | All actions in one group, so an infra bump is mixed with the rest | Group minor and patch only; say in `AGENTS.md` to move the infra pin with `tools/ci/repin.py` | Low | No | 3 |
| Auto-merge with a merge queue | The shared workflow wants `merge-method: ""` on a queued branch | Not passed, so it defaults to `squash` | Pass it | Low | No | 3 |
| Workflow analysis | Weekly `zizmor.yml` calling the shared workflow; pull requests covered by `ci.yml` | `ci.yml` runs the shared one, and `zizmor.yml` runs a second, older hand-written scan | Replace with the template's | Low | No | 3 |
| Dependency review | A `Scan dependency diff` job in `ci.yml` using the shared action | A workflow of its own | Move into `ci.yml` under the same job name, which is the required check | Medium: the check name must neither vanish nor appear twice | No | 3 |
| Docs publishing | Shared `docs.yml` builds, shared `docs-deploy.yml` deploys | Hand-written build and deploy on `main` | Use the shared pair | Medium: only runs when `main` moves, so a release is the first real run | No | 3 |
| Workflow permissions | Top level `permissions: {}`, each job grants its own (standard 11.1) | `ci.yml`, `docs.yml` grant `contents: read` at the top | Move to the jobs | Low | No | 3 |
| Build matrix | Shared `build.yml` with preset-only legs | Hand-written `build-and-test` | Needs the presets to carry the compiler and Qt path, and has no place for the translations check. Later | Medium to high | Yes: changes what blocks a merge | - |
| What runs when | macOS and mobile after the merge or nightly (standard 11.2) | Every ready pull request builds everything | Decide, then change | Medium | Yes | - |
| CMake and Ninja in CI | Shared `setup-cmake`, `setup-ccache`, `run-ctest` | `lukka/get-cmake`, no ccache | With the move to `build.yml` | Low | No | - |
| `actionlint` | On pull requests that touch `.github/`; `.github/actionlint.yaml` | Neither | Add the config now; the job later | Low | No | 2 (config) |
| Nightly analysis | clang-tidy, MSVC `/analyze`, TSan; failures open an issue | Nightly CodeQL and fuzzing only | New workflow. Later: it will turn up findings | Medium | No | - |
| Nightly failures | `report-nightly-failure` on every scheduled engine | CodeQL only | Add to OSV and fuzzing | Low | No | - |
| Quality history and badges | `quality-history` branch (standard D11) | None | Later | Low | No | - |

### Repository administration as files

| Area | Template or standard | Here | What to do | Risk | Owner | PR |
|---|---|---|---|---|---|---|
| Rulesets | `.github/rulesets/*.json` | None; the live five match the shared defaults | Add files that mirror the live rulesets | Low: a file applies nothing | To apply any change | 2 |
| Labels | `.github/labels.json` | None; the live repository has every standard label and some extras | Add the file | Low | To apply, or to delete extras | 2 |
| Repository settings | `repo-settings.json` with merge, Actions, security, Pages and environment blocks | Description, homepage and topics only | Add the blocks (they match the live settings) and the topics `cpp`, `cmake`, `vcpkg` | Low | To apply the topics | 2 |
| Preprocessor check lists | `tools/preprocessor-allowlist.txt`, `-exclude.txt` | Baseline only | Add them | Low | No | 2 |
| Plan table | Lists the administration files | Does not | Add the new paths | Low | No | 2 |
| `.gitignore` | `/stage/`, `/dist/`, `.venv/` | Missing | Add | Low | No | 2 |

### Build, tests and code

| Area | Template or standard | Here | What to do | Risk | Owner | PR |
|---|---|---|---|---|---|---|
| Python requirements | `requirements/` | `docs/requirements.*` and `ci/requirements-*` | Move both to `requirements/`, keep the hashes | Low | No | 4 |
| Test labels | Every CTest test carries `unit`, `integration`, `ui` or `perf` (standard 6.1) | No labels | Add them | Low | No | 5 |
| Shared CMake modules | `cmake/icl` on the module path: `FindQt6`, `IclWarnings`, `IclCoverage` | Own copies; only `IclVcpkgRoot` is used | Use the shared ones where the flags are the same | Low | No | 6 |
| Hardening flags | `icl::hardening` on shipped targets | None | Changes the shipped binaries; needs a release dry run | Medium | Yes | - |
| Thread sanitizer | A preset and a job (standard 6.3) | None, and the app uses `QtConcurrent` | With the nightly workflow | Medium | No | - |
| `qmllint` and format checks in CI | In the pull request gate (standard 5.2, 7.6) | Not run | Later: fix findings first | Low to medium | No | - |
| Performance budgets | Benchmarks compared in CI (standard 6.5) | Built, not compared | Later | Medium | No | - |
| Fuzzing | libFuzzer jobs with seed and regression corpora (standard 6.6) | ClusterFuzzLite, no corpora | Add corpora; keeping ClusterFuzzLite needs the standard to allow it | Low | Yes | - |
| Portable library rules | No exceptions or RTTI, include check (standard 3.1) | `src/lib` is free of GUI and platform code but not checked | Decide whether `src/lib` is declared portable | Medium | Yes | - |
| Tracy | On in Debug (standard 8) | Absent | New dependency | Medium | Yes | - |

### Documentation and community files

| Area | Template or standard | Here | What to do | Risk | Owner | PR |
|---|---|---|---|---|---|---|
| Pull request template | The template carries none; the organisation default applies | A local one without the changelog, sign-off and `agent/*` checks | Delete it, so the organisation's applies | Low | No | 7 |
| Feature request label | `feature` | `enhancement` | Change the form | Low | Retagging old issues | 7 |
| `AGENTS.md` rows | Infra pin, `plan.json`, preprocessor baseline, SPDX headers | Missing | Add | Low | No | 7 |
| Stale statements | - | `docs/ci.md` says there is no iOS release job; `docs/branch-protection.md` says `CI Status` includes CodeQL and leaves out `quality-history` | Correct | Low | No | 7 |
| Threat model | `docs/security.md` (standard 14) | None | Write one when the game's network and storage plans are settled | Low | No | - |
| API reference | Doxygen pages (standard 14) | None | Later | Low | No | - |

### The product (changes what ships; none of these is planned here)

Each changes the user interface, the package contents or store behaviour, so each needs the owner.

| Area | Standard or the games | Here | What to do | Owner |
|---|---|---|---|---|
| Notices | Generated third-party notices, shipped in every package and shown in About (standard 7.5) | A hand-written licences dialog; most packages carry no licence files | `IclNotices`, then the About page | Yes |
| CJK font | A bundled font for phones and the web (standard 7.4) | Falls back to system fonts | Bundle a subset; adds size | Yes |
| Language choice | Walk the system's preferred languages (standard 7.2) | Takes one locale | Change behaviour | Yes |
| Dictionary load | Off the UI thread (standard 7.6) | Runs on it | With the game work | Yes |
| Android icon and version code | Adaptive icon; a version code that rises | Neither | Needed before Google Play | Artwork |
| iOS privacy manifest | `PrivacyInfo.xcprivacy` | None | Needed before the App Store | Check the declarations |
| Upside-down iPhone | Not offered (standard 7.7) | Listed in `Info.plist.in` | Remove it, with a screen-size test | Yes |
| Store listing drafts | `docs/store/`, privacy and support pages | None | With the store work | Content |
| English word list | A source and licence on record | Not recorded | Must be settled before testers outside the project, a store listing or a public web build | Yes |
| The name | - | "Countdown" is a television programme's name | Decide the product name and the "unofficial" wording before any store listing | Yes |

## Order of pull requests

Each is behaviour-neutral: the program, its results, its interface, its word lists and its saved settings do not
change.

| # | Pull request | Touches | Depends on |
|---|---|---|---|
| 1 | This page | `docs/` | - |
| 2 | Repository administration as files | `.github/rulesets`, `labels.json`, `repo-settings.json`, `actionlint.yaml`, `tools/preprocessor-*`, `.gitignore`, `plan.json` | - |
| 3 | Workflows on the shared pieces | `.github/workflows`, `dependabot.yml`, `docs/ci.md`, `docs/branch-protection.md` | #176 |
| 4 | Python requirements in `requirements/` | `requirements/`, the workflows and scripts that install from them | 3 |
| 5 | CTest labels | `tests/CMakeLists.txt`, `docs/testing.md` | - |
| 6 | Shared CMake modules | `CMakeLists.txt`, `cmake/`, `docs/building.md` | - |
| 7 | Community files, `AGENTS.md` and stale documentation | `.github/PULL_REQUEST_TEMPLATE.md`, issue forms, `AGENTS.md`, `docs/` | 3 |

## Waiting for the owner

- [ ] Merge [#176](https://github.com/iainchesworthlabs/countdownsolver/pull/176) (infra `v0.1.42`).
- [ ] After pull request 2: run `admin/apply.sh` (dry run first) to apply the added topics. The rulesets and
      settings files mirror what is already live.
- [ ] Decide whether to delete the unused labels (`duplicate`, `invalid`, `question`, `wontfix`) and to retag
      `enhancement` issues as `feature`.
- [ ] Delete the secrets no workflow reads, once the new iOS job has passed: `IOS_DIST_CERTIFICATE_BASE64`,
      `IOS_DIST_CERTIFICATE_PASSWORD`, `APPLE_TEAM_ID`, `APPLE_PROVISIONING_PROFILE_NAME`.
- [ ] Confirm that `src/lib` and `src/app` stay.
- [ ] Decide: the shared build matrix and which platforms block a merge; hardening flags; Tracy.
- [ ] A contact address for `SECURITY` and the code of conduct, here and in the organisation defaults.
- [ ] The origin and licence of the English word list.
- [ ] The product name and the "unofficial" notice.
- [ ] The site set-up in the next section, when package D starts.

## What the WebAssembly and site package inherits

Nothing below is built by the pull requests above.

### Code that stands in the way of a WebAssembly build

Found by reading; none has been tried with Emscripten.

1. `src/app/CMakeLists.txt` has no Emscripten branch when it picks the platform file, and Emscripten sets `UNIX`, so
   the Linux file would be compiled. Add `src/app/platform/wasm/` and the branch.
2. `src/app/solver.cpp` solves with `QtConcurrent::run` and CMake requires `Qt6::Concurrent`. The games use the
   single-threaded Qt kit, because threads need special headers from the host. CMake should pick a version without
   threads that still sends `numbersSolved`; a long solve would then block the page, so measure it.
3. No Japanese or Chinese font is bundled, and a browser has no system fonts for Qt to fall back on.
4. The install rules and `cmake/Packaging.cmake` exclude only Android and iOS, so a web build would take the Linux
   branch.
5. A player's own `words.txt` is read from the configuration directory, which does not persist in a browser. The
   Settings text about it needs a web answer.
6. The English list (1.1 MB) is parsed on the UI thread at start and on each language change, and the fonts add about
   2.4 MB. Set a download size budget.
7. `QSettings` becomes browser storage; check that blocked storage does not stop the app.
8. `cmake/BuildTarget.cmake` would report an unknown system and processor.

### Files to add, following `heart-boom-maths`

- CMake: a `wasm-release` preset (Qt's WebAssembly kit, `QT_HOST_PATH`, tests off); a module that assembles the site
  folder and compresses the `.wasm`; `emscripten` `5.0.5` (the version Qt 6.12.0's kit accepts) in
  `.github/toolchain-versions.json`, checked by `tools/ci/check_toolchain_versions.py`.
- Workflows: `wasm-build.yml`, `publish-site.yml`, the actions `web-build` and `docs-site`, a new `docs.yml` that
  deploys to the company site, and a `site` job in `release.yml` for final tags.
- Site: `docs/icl-app.json`, `docs/theme.css`, `docs/site/landing.md`, privacy and support pages,
  `tools/docs/` (site kit, `site_paths.json`, hook), the web page files under `src/app/web/` with a content security
  policy, and the checks that go with them (`check_site_kit.py`, `check_site_pages.py`, `check_web_site.py`,
  `web_smoke.mjs`).
- `.github/rulesets/site-publish-only.json`, `refs/heads/site` in `branch-names.json`, new paths in `plan.json`,
  `site_url` in `mkdocs.yml`.

### What the owner sets up for it, in this order

1. In `icl-site`, add the app (slug, repository, repository id, role name, publish branch `site`) and deploy.
2. Customise the repository's OIDC subject claim (`repo`, `context`, `event_name`).
3. Create the secrets `DOCS_ROLE_ARN`, `DOCS_PREVIEW_ROLE_ARN`, `DOCS_BUCKET`, `DOCS_DISTRIBUTION_ID`.
4. Create the `site-release` environment with a required reviewer **before** the workflows merge; without one they
   publish at once.
5. Apply the updated `branch-names` ruleset, create the `site` branch, then add `site-publish-only`.
6. Change the repository homepage and turn GitHub Pages off.

The games need no DNS change: each is a path on the company site. The standard (D12) still says GitHub Pages, so
moving is itself a decision. The privacy and support addresses go into store listings, so choose the slug once. Links
to the present documentation site are in `README.md`, the issue forms and `ci/README.md`.
