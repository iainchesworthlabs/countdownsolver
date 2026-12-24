# Word lists

The Letters and Conundrum games need a list of valid words for each language. This page says where each bundled list
comes from, under what licence, where its notice is, and how to rebuild it. The files are in
`apps/countdownsolver/resources/dictionary/`, whose [README](https://github.com/iainchesworthlabs/countdownsolver/blob/develop/apps/countdownsolver/resources/dictionary/README.md)
describes the filter each builder applies.

Japanese and Simplified Chinese have no list of their own and play the English rounds.

## The lists

| Language | List | Source and version | Licence | Notice | Rebuild |
|---|---|---|---|---|---|
| English | `words_en.txt` | [SCOWL](http://wordlist.aspell.net/) 2020.12.07, sizes up to 80 | `LicenseRef-SCOWL` (permissive, with the UKACD notice) | `LICENSES/LicenseRef-SCOWL.txt`; Settings, Third-party licences | `python3 tools/build_word_list.py` |
| French | `words_fr.txt` | [Dicollecte](https://grammalecte.net/) French dictionary 7.7, `fr-classique` (about 237,000 words) | MPL-2.0 | `words_fr.json`; Settings, Third-party licences; `LICENSES/MPL-2.0.txt` | `python3 tools/build_word_list_fr.py` |
| German | `words_de.txt` | [enz/german-wordlist](https://github.com/enz/german-wordlist), tag `tanglet-20260903` (about 211,000 words) | CC0-1.0 | `words_de.json`; Settings, Third-party licences; `LICENSES/CC0-1.0.txt` | `python3 tools/build_word_list_de.py` |
| Spanish | `words_es.txt` | [RLA-ES](https://github.com/sbosio/rla-es) 2.9 (Hunspell, about 269,000 words) | GPL-3.0-or-later, chosen from its GPL, LGPL and MPL options | `words_es.json`; Settings, Third-party licences; `LICENSES/GPL-3.0-or-later.txt` | `python3 tools/build_word_list_es.py` |
| Arabic | `words_ar.txt` | [Ayaspell](http://ayaspell.sourceforge.net/) Arabic dictionary 3.5, `ar.dic` (about 352,000 words) | GPL-2.0-or-later, chosen from its GPL, LGPL and MPL options | `words_ar.json`; Settings, Third-party licences; `LICENSES/GPL-2.0-or-later.txt` | `python3 tools/build_word_list_ar.py` |
| Hebrew | `words_he.txt` | [Hspell](https://hspell.sourceforge.net/) 1.4, as the LibreOffice `he_IL` dictionary (about 434,000 words) | AGPL-3.0-only | `words_he.json`; Settings, Third-party licences; `LICENSES/AGPL-3.0-only.txt` | `python3 tools/build_word_list_he.py` |
| Yiddish | `words_yi.txt` | [YIVO Yiddish spell checker](https://extensions.libreoffice.org/extensions/yiddish-spell-checker-yivo) 0.0.3 by Simcha Taub (about 46,500 words) | GPL-3.0-or-later, chosen from GPL-3.0-or-later and CC BY-SA 3.0 | `words_yi.json`; Settings, Third-party licences; `LICENSES/GPL-3.0-or-later.txt` | `python3 tools/build_word_list_yi.py` |

Each row changes when the list it describes is replaced. The tools:

- `tools/build_word_list.py` builds the English list and its notice.
- `tools/build_word_list_<code>.py` builds the list for another language, and `words_<code>.json` beside it, which
  holds the licence entry that Settings shows (its licence name and link, its copyright line and the full notice text).
  They share `tools/word_list_lib.py`.

Every tool downloads one pinned release, checks its SHA-256 and reads it without unpacking or running it. `--archive
FILE` uses a copy you downloaded already. `--check` writes nothing and fails if a committed file differs from what the
release produces. `COUNTDOWN_CHECK_WORD_LISTS=1 python3 -I -m unittest discover -s tools/ci -p 'test_word_lists.py'`
runs `--check` for every tool; the rest of that test needs no network and runs in CI.

Changing a list changes the game's answers and the future Daily sets of that language. For how such a change takes
effect, see [the specification](product/spec.md).

## Audit, 12 December 2026

This is what was found before the lists were replaced. It is kept so that the reasons stay with the change.

The English list was replaced on 11 December (SCOWL, pull request #185) because its sources could not be confirmed. The
six other lists are 181 to 618 words. They were written in the repository on 14 July 2026 (commit `1e0c7aa`, "placeholder
dictionaries"), and no source or author is recorded for any of them. `REUSE.toml` called them the project's own work. A
list that short cannot give a game, and a claim that nobody can check is not one a store release can rest on, so all six
are **unconfirmed** and each is replaced by a list built from an openly licensed source. Each replacement is its own pull
request, so that one can be reviewed or reverted alone.

| Language | Replacement | Licence the replacement is used under | Why this one |
|---|---|---|---|
| French | Dicollecte `fr-classique` 7.7 (Hunspell) | MPL-2.0 | The established free French dictionary. File-level copyleft only; the notice and source link travel with it. |
| German | `enz/german-wordlist`, tag `tanglet-20260903` | CC0 1.0 | Built for word games and excludes names, abbreviations and old spellings. The repository does not say where its first words came from. |
| Spanish | RLA-ES 2.9 (Hunspell) | GPL-3.0-or-later, chosen from its GPL, LGPL and MPL options | The established free Spanish dictionary. |
| Arabic | Ayaspell `hunspell-ar` 3.5 | GPL-2.0-or-later, chosen from its GPL, LGPL and MPL options | The established free Arabic dictionary. |
| Hebrew | Hspell 1.4, in its LibreOffice form | AGPL-3.0 | Every Hebrew list that is not tiny comes from Hspell. See the decisions below. |
| Yiddish | Simcha Taub's YIVO spell checker 0.0.3 | GPL-3.0-or-later, chosen from GPL-3.0-or-later and CC BY-SA 3.0 | The only large list found. See the decisions below. |

### Decisions and checks that belong to the owner

- **Copyleft.** Spanish, Arabic, Hebrew and Yiddish come under a GPL-family licence. They are compatible with this
  project's GPL-3.0-or-later, and the app already ships under it, but they join the question of how the app can be
  distributed through the App Store, which the Apple terms and GPL do not settle in the app's favour. French (MPL-2.0)
  and German (CC0) add no such condition.
- **Hebrew is AGPL-3.0**, "version 3" without "or later". It is compatible with GPL-3.0-or-later, and it also asks that
  anyone who uses the list over a network be offered its source, which the web build already does for the whole app.
  If that is not acceptable, the options are to keep a small list, to have a native speaker write one, or to ask the
  Hspell authors for another licence.
- **Yiddish's file has no licence header.** The licence comes from the extension's distribution page ("GPLv3+ and
  Creative Commons BY-SA 3.0"), and the list is partly derived from an older list under LGPL, GPL and MPL. Ask the
  author to confirm it in writing.
- **Slurs.** English has SCOWL's own list of racial slurs. For the other languages no credible list under a compatible
  licence was found: the one broad profanity list that exists (LDNOOBW, CC BY 4.0) is mostly ordinary words, and
  there is none for Hebrew or Yiddish. Each pull request says what was removed. A native speaker should review it.
- **Spelling.** The Hebrew list follows the spelling before the Academy's 2017 rules. Arabic, Hebrew and Yiddish need a
  native speaker to look at the words, which are mostly generated forms.
