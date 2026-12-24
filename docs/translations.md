# Translations

The app's UI chrome (menus, buttons, Settings) is translated via Qt
Linguist. This page covers updating an existing translation and adding a
new one — see [How to play](how-to-play.md#languages) for what's
translated today versus what's still English-only.

## How it fits together

Translation source files live at `apps/countdownsolver/translations/countdown_<code>.ts`
(Qt Linguist XML), one per language:

| Code | Language | File |
| --- | --- | --- |
| `fr` | Français | `countdown_fr.ts` |
| `de` | Deutsch | `countdown_de.ts` |
| `es` | Español | `countdown_es.ts` |
| `ar` | العربية | `countdown_ar.ts` |
| `he` | עברית | `countdown_he.ts` |
| `yi` | יידיש | `countdown_yi.ts` |
| `ja` | 日本語 | `countdown_ja.ts` |
| `zh_CN` | 简体中文 | `countdown_zh_CN.ts` |

Japanese and Simplified Chinese have a single plural form, so each plural message holds one
`<numerusform>`. They translate the interface only: the Letters and Conundrum rounds stay on the
English dictionary and alphabet (see below). A native speaker has not yet reviewed either file.

English is the literal `qsTr()`/`tr()` source text. `countdown_en.ts` holds only the strings with a count (`%n`), so that
the app writes "1 point" and "2 points".
`apps/countdownsolver/CMakeLists.txt`'s `qt_add_translations()` call wires these into
the build: it scans every QML file already registered to the
`countdownsolver_qml` target for translatable strings, plus `solver.cpp`
(listed explicitly, since it lives in the separate `countdownsolver_core`
target). At build time this compiles each `.ts` to a `.qm` and embeds it
as a resource under `:/i18n`; `LanguageManager` (`apps/countdownsolver/language_manager.cpp`)
loads the matching `.qm` when a language is selected.

## Updating an existing translation

Write the English text in the [writing style](writing-style.md). `python3 tools/ci/check_ste.py` reads it from
`countdown_fr.ts`, so refresh the catalogues before you run the check.

1. Regenerate the `.ts` files from current source strings — this is the
   same target CI runs:

   ```sh
   cmake --build --preset <preset> --target update_translations
   ```

   Any new or changed `qsTr()`/`tr()` string shows up as a `<translation
   type="unfinished">` entry (empty, or holding the last-known text) in
   the relevant `.ts` file(s).
2. Open the `.ts` file in **Qt Linguist** (ships with Qt), or edit the
   `<translation>` elements directly, and fill in/review each unfinished
   entry. Linguist clears `type="unfinished"` for you when you mark a
   string reviewed; editing by hand, remove the attribute yourself.
3. Rebuild normally (`cmake --build --preset <preset>`) to recompile the
   `.qm` and pick up your changes.

Before opening a PR, confirm nothing is left unfinished — this is exactly
what CI checks:

```sh
grep -rn 'type="unfinished"' apps/countdownsolver/translations/*.ts
```

Two CI jobs enforce this: **"Check translations are up to date"** reruns
`update_translations` against your changes and fails if that produces any
unfinished entries (catches a string you changed but never re-translated),
and **"Translations complete"** greps the committed `.ts` files as-is
(catches one left `unfinished` by hand). Both need to pass.

### Plural forms

Some strings use Qt's `%n` syntax (e.g. `qsTr("%n letter(s)", "", count)`
in `LettersPage.qml`), which Linguist represents as multiple
`<numerusform>` entries per message — most languages need two (singular/
plural), but Arabic's six grammatical plural categories mean
`countdown_ar.ts` has six `<numerusform>` entries per plural message. Fill
in all of them, not just the first.

### Finding a string

`lupdate` groups each `.ts` file's messages into a `<context><name>`
block named after the QML component it came from (`NumbersPage`,
`LettersPage`, `ConundrumPage`, `SettingsPage`, `Main`, plus the shared
components that carry text: `LicensesDialog`, `ViewToggle`, `Tile`) — use
that to jump straight to the right area of a large `.ts` file. Strings in
`solver.cpp` appear under `countdown::app::Solver`.

### What is and isn't translated

Everything a person reads is `qsTr()`/`tr()`. Two kinds of text are
deliberately left as they are: **proper names** — library and font names
(`Qt 6`, `Barlow Condensed`) and the titles of licences (`SIL Open Font License,
Version 1.1` is cited in English whatever the UI language) — and the module
names inside a translated sentence (`Core`, `Quick`, ...).

Strings that exist only as *accessible names* — the text a screen reader
announces instead of a glyph, such as `Backspace` for the `←` button or
`Empty` for a blank tile — are translated like any other: they go through
`qsTr()` in the QML and appear in the `.ts` files under the component's
context.

## Adding a new language

Translating the UI chrome is only part of it — a new language needs a few
things wired up before it's selectable at all:

1. Add `translations/countdown_<code>.ts` to the `TS_FILES` list in
   `qt_add_translations()` (`apps/countdownsolver/CMakeLists.txt`), then run
   `update_translations` to generate the initial file and translate it as
   above.
2. Add `{code, "Native name"}` to the `kLanguages` array in
   `apps/countdownsolver/language_codes.cpp`. **This step is easy to miss** — without
   it, `LanguageManager::setLanguage()` rejects the code as unsupported
   and the language never appears in the Settings dropdown, even with a
   fully-translated `.ts`/`.qm`.
3. If the script is right-to-left, no extra code is needed —
   `LanguageManager` derives layout direction from `QLocale(code)`
   automatically. If it needs a font `Theme.qml`'s default (Barlow, which
   is Latin only) doesn't cover — as Arabic (Cairo) and Hebrew and Yiddish
   (Noto Sans Hebrew) do — add it to `Theme.qml`'s `rtlFonts` map, bundle it
   in `apps/countdownsolver/CMakeLists.txt` and register it in `main.cpp`. Check that the
   font has every character of the translation and of the word list.

When a Japanese or Chinese translation uses a new character that the web version's font does not have,
`tools/ci/test_cjk_fonts.py` fails: run `python3 tools/build_cjk_fonts.py` and commit the fonts.

That covers UI chrome. **Gameplay is a separate, bigger step** if you're
adding a *new* language beyond the six already wired up (French, German,
Spanish, Arabic, Hebrew, Yiddish — see
[How to play → Languages](how-to-play.md#languages)): it needs a
`letters::Alphabet` mapping in `alphabet_for_language()` and a bundled
dictionary resource in `dictionary_resource_for_language()` (both in
`apps/countdownsolver/solver.cpp`), registered as a Qt resource in `CMakeLists.txt`.
Japanese and Simplified Chinese are the two translated languages without one: they play the English
rounds. Don't assume a translated UI alone implies a playable round in that
language — check whether both of those are wired up too.
