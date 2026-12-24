# The web version

The app builds to WebAssembly and runs in a browser. It uses Qt's **single-threaded** kit, because the
threaded one needs cross-origin isolation headers that the company site does not send.

## Build it

You need Qt 6.12.1's `wasm_singlethread` and desktop kits, and Emscripten 5.0.5 (the one release that Qt
kit accepts), activated so that `EMSDK` is set.

```sh
export COUNTDOWN_QT_WASM_ROOT=<qt>/6.12.1/wasm_singlethread
export ICL_QT_ROOT=<qt>/6.12.1/<desktop kit>
cmake --preset wasm-release
cmake --build --preset wasm-release
python3 -m http.server --directory build/wasm-release/site
```

`build/wasm-release/site` is the whole site: static files that any host can serve. CI builds it with
`.github/actions/web-build` (the `WebAssembly build` workflow) and keeps it as an artifact.

## How it differs from the other versions

| | In the browser |
|---|---|
| Window | Fills the page, with the phone, tablet or desktop layout that suits its size |
| Numbers solve, dealing a round, the reveal, building the Daily set | Run on the only thread, so the page does not respond until they finish (a moment, with a "working" state drawn first) |
| Custom `words.txt` | Not available: a page has no folder that lasts |
| Settings | Kept in the browser's storage |
| Japanese and Chinese | A browser gives Qt no system fonts, so this version has its own: Noto Sans JP and Noto Sans SC, reduced to the characters in common use (`tools/build_cjk_fonts.py`). A rare character in a player's name can show as an empty box |

## Size

The WebAssembly is about 17 MB compressed, of which the Japanese and Chinese fonts are 1.4 MB. It is stored as
`.wasm.gz` and unpacked by the page, because the host does not compress a file that large.

## Hosting

The site is `https://iainchesworthlabs.com/countdownsolver/`: these pages, with the web app under `app/`.

| What | How |
|---|---|
| A final release | The `site` job of `release.yml` moves the branch `site` to the tag, which publishes the pages and the app |
| A change to pages between releases | `publish-site.yml` runs in `site-release` (no approval needed) and copies the files in `tools/docs/site_paths.json` to `site` |
| The deploy itself | `site.yml`, on a push to `site`: it assumes this repository's role in the company's AWS account (no stored keys) |

The pages have the header and the footer of the company site. `tools/docs/site-kit/v1/` is an exact copy of the company kit
(`https://iainchesworthlabs.com/assets/v1/`), and `tools/docs/site_shell_hook.py` puts it into the MkDocs build. The build
fails if a file of the copy does not match the kit's own checksums. To move to a newer kit, replace the whole folder. The
kit's footer says that the site loads nothing from other sites, so do not add web fonts, remote scripts or remote pictures.

The AWS roles (in `icl-site`), the `DOCS_*` secrets, the repository's OIDC subject claim and the `site-release`
environment (no required reviewer) are set up. Two rulesets in `.github/rulesets/` are applied: `branch-names`, which
allows the branch `site`, and `site-publish-only`, which lets only the release bot move it.
