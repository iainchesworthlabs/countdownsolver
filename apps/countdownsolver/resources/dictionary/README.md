# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_de.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_es.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_ar.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_he.txt` | about 434,000 | Generated from the word forms of [Hspell](https://hspell.sourceforge.net/) 1.4. | [AGPL-3.0-only](../../../../LICENSES/AGPL-3.0-only.txt) |
| `words_yi.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |

Every source, version, licence and notice is in [word lists](../../../../docs/word-lists.md). A person can use their own list instead: see [Getting started](../../../../docs/getting-started.md#using-your-own-word-list).

## The other lists

`tools/build_word_list_<code>.py` builds each of them, and `words_<code>.json` beside it, from one pinned release (`--check`
confirms the committed files match). `tools/word_list_lib.py` holds what they share. Each list's filter is below.

## The English list

Do not edit `words_en.txt` by hand. [`tools/build_word_list.py`](../../../../tools/build_word_list.py) writes it:

```sh
python3 tools/build_word_list.py          # download SCOWL and rebuild
python3 tools/build_word_list.py --check  # confirm the committed files match
```

The script takes:

- SCOWL's `english`, `british`, `british_z` and `british_variant_1` words: British spelling, both *-ise* and *-ize*.
  American-only spellings such as *color* are not accepted.
- Sizes up to 80, the largest SCOWL describes as valid words.
- Only SCOWL's `words` files, which leaves out proper names, capitalised words, abbreviations and contractions.
- Words of 2 to 9 letters, with accents removed.

It then removes the racial slurs in SCOWL's `misc/offensive.1` and `misc/offensive.2`, and a short list in the script of
letter plurals and unit symbols that SCOWL files as words (*cs*, *kb*). Swear words stay.

A change to this list changes the game's answers.

## Licence

SCOWL may be used, changed, distributed and sold provided its copyright and permission notice go with it. Size 80
includes words from the UK Advanced Cryptics Dictionary, whose licence asks for its copyright notice to be displayed
prominently and its document to be included word for word. `LICENSES/LicenseRef-SCOWL.txt` holds both, and the app
shows it under Settings, Third-party licences.

## The French list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The German list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Spanish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Arabic list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Hebrew list

`python3 tools/build_word_list_he.py` writes `words_he.txt` and `words_he.json` (the entry that Settings, Third-party
licences shows, with Hspell's notice and the AGPL link). `--check` confirms the committed files match. Hspell's own
release holds stems and Perl generators, which the tool does not run; it reads the files that the LibreOffice
dictionaries repository generated from Hspell 1.4 (`he_IL.dic`, `he_IL.aff`, `README_he_IL.txt`) and Hspell's `LICENSE`
file, each pinned and checksummed. `--archive-dir DIR` reads copies of them from a folder. The script takes:

- The 469,509 entries of `he_IL.dic`. Each is already a whole word form, so no affix rules are applied; the flags after
  the slash only say which prefixes may be added, and are ignored. The list is Hspell's largest build: it has every
  form of a verb with its object suffixes (*שריכתכן*) and of a noun with its possessive suffixes, so it holds many forms
  that nobody writes.
- Words made only of the 22 Hebrew letters, 2 to 9 letters long. The five final letters (ך ם ן ף ץ) stay as written, and
  play as the ordinary letters. There is no niqqud. An entry with a quote or an apostrophe (an abbreviation such as
  *א"י*) is dropped. Words are in the composed form (NFC), which changes nothing for Hebrew.

It then removes what is not a word:

- A word that ends in the ordinary כ, מ, נ or צ (110 of them, such as *וכשבכ*): Hebrew uses the final form there, and these
  are strings of prefixes. Words that end in an ordinary פ stay, because foreign words (*טיפ*, *סקופ*) are written so.
- A two-letter string made of two prefix letters (ו ה ב כ ל מ ש), such as *וב* or *מב*, other than the real words *בה בו
  בל בם הב הם וו כה כל לב לה לו לש מה מל מש שב שה של שם שש*. This reads the 265 two-letter entries; 8 more were removed
  this way.
- 137 names of countries, cities, regions and people with no other meaning (*ירושלים*, *אברהם*, *פריז*), from a short list in
  the script. Hspell does not mark names, so no rule finds them. Many given names, surnames and place names remain,
  and so do names that are also words (*דוד*, *טל*, *שרה*).
- Slurs: *כושי* with its feminine and plural forms, the one word that is certain. No Hebrew list of slurs under a
  compatible licence exists (LDNOOBW has none for Hebrew). Swear words (*זונה*, *שרמוטה*, *חרא*) stay. A native speaker
  should review the list, and may want to add *יהודון* and *פגוט*, which are in the source.

**The spelling is Hspell's, which follows the Academy's rules before 2017.** Hspell 1.4 is the last release to do so, and
no later one exists. Some common words in today's spelling are therefore missing: *אמא* (the list has *אימא*), *חוכמה*
(*חכמה*), *מוזיאון* (*מוזאון*), *מטריה* (*מטרייה*). A player who types the new spelling is told it is not a word.

The list is under the GNU Affero General Public License, version 3 ("version 3", not "or later", in Hspell's own
`LICENSE`). It is compatible with this project's GPL-3.0-or-later (GPLv3, section 13), and it adds the AGPL's request
that a user of a changed version over a network be offered its source. The app is already offered as source, including
the web build. The notice is in `words_he.json` and appears in the app. The text is
[`LICENSES/AGPL-3.0-only.txt`](../../../../LICENSES/AGPL-3.0-only.txt). **This needs the owner's decision**: see
[word lists](../../../../docs/word-lists.md).

## The Yiddish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).
