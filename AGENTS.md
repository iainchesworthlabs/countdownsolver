# Instructions for coding agents

This file applies to any automated contributor. Read it before changing the repository. People contributing by hand
will also find it a short list of what the checks expect; [CONTRIBUTING](docs/CONTRIBUTING.md) has the rest.

## Working rules

- Work on a branch named `feature/<slug>`, `bugfix/<slug>`, `docs/<slug>`, `chore/<slug>` or `agent/<slug>`, with a
  lower-case slug and hyphens. The `branch-names` ruleset enforces the prefix. Never commit to `develop` or `main`
  directly.
- Commit with `git commit -s`. Write the subject in the imperative, 72 characters or fewer, and the body as a plain
  description of what changed and why.
- Before pushing, commit and run `python3 tools/ci/precheck.py`. It runs the static checks of the pull request gate on
  your commits.
- Open pull requests against `develop`. Fill in the pull request template, which is the organisation's default (from
  [`iainchesworthlabs/.github`](https://github.com/iainchesworthlabs/.github)). Squash merge is the only method.
- Build and test with the presets in `CMakePresets.json` (`linux-gcc-debug`, `windows-msvc-debug`,
  `macos-clang-debug`). A change to code runs the preset for the machine at hand, and its tests, before the pull
  request.
- Do not create or edit secrets, tags, releases, repository settings or rulesets. The owner does those.
- Do not change what the program does without the owner's say: the solver's results, the user interface, the word
  lists or the saved settings. Tests that pin them are not edited to make a change pass.
- Do not edit `cmake/icl/`. It is copied from `icl-common-infra`; change that repository and run
  `python3 tools/ci/sync_cmake.py`.

## Code rules

- C++23, extensions off. The standard for all projects is
  [`docs/standard.md`](https://github.com/iainchesworthlabs/icl-common-infra/blob/develop/docs/standard.md) in
  `icl-common-infra`. This repository keeps the conventions it already had, which the standard allows:
  - Format: the repository's `.clang-format` (Google-based, attached braces, 100 columns). Run `clang-format` on
    changed files.
  - Names: [CONTRIBUTING](docs/CONTRIBUTING.md#code-style) lists them, and `.clang-tidy` checks them. The code that QML
    sees under `apps/countdownsolver` is `camelCase`.
  - Return `std::expected` for failures that are expected; do not throw for them.
- Add no new `#if`, `#ifdef` or `#elif` on a platform, a compiler or a library version. CMake chooses the platform
  code (`apps/countdownsolver/platform/<os>/`, [architecture](docs/architecture.md)).
- Qt belongs in `apps/countdownsolver`. `libs/solver` (`countdown::solver`) has no GUI and no platform code.
- New behaviour comes with a test ([testing](docs/testing.md)).

## If you change X, update Y

| You change | Also update |
|---|---|
| A behaviour a person using the program would notice | A fragment in `changelog.d/` (`<slug>.<type>.md`; see its `README.md`) |
| A public header in `libs/solver/include` | The tests, and `docs/architecture.md` when the layout changes |
| A CMake option or preset | `docs/building.md` |
| A toolchain version | `.github/toolchain-versions.json`, then `docs/ci.md`; the `Toolchain pins` job checks the workflows against it |
| A workflow in `.github/workflows` | `docs/ci.md`; pin every `uses:` to a full SHA with a version comment |
| `release.yml`, a signing variable or a secret name | `docs/releasing.md`, and `tools/ci/release_preflight.py` (the names a run needs) |
| A dependency in `vcpkg.json` | Nothing else; the baseline check and Dependabot cover the fork |
| The `icl-common-infra` pin | Use `tools/ci/repin.py` with the newest tag, in its own pull request. It moves the `uses:` lines and `cmake/icl/` together. Never edit the SHAs by hand and never add a commit to a Dependabot branch |
| A new top-level path or workflow, or which paths need a build | `.github/ci/plan.json` |
| Preprocessor directives, so that a file has fewer | Lower the count in `tools/preprocessor-baseline.json` with the checker's `--update-baseline`; the count must not rise |
| A new source file | The SPDX header, copied from an existing file |
| Test labels, or coverage | `docs/testing.md`, and `tools/coverage-floors.json` (raise a floor when coverage rose) |
| The Linux package files or their dependencies | `apps/countdownsolver/packaging/linux/Packaging.cmake`, and `docs/building.md` |
| A string the user sees | `qsTr` or `tr` in the [writing style](docs/writing-style.md), then refresh the catalogues with the `update_translations` target ([translations](docs/translations.md)) |
| A public page (`PAGES` in the script) or the store text | `python3 tools/ci/check_ste.py`, which tests the [writing style](docs/writing-style.md) |
| A language or a word list | `docs/translations.md` and `docs/how-to-play.md` |
