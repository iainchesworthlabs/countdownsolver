# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_de.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_es.txt` | about 269,000 | Generated from [RLA-ES](https://github.com/sbosio/rla-es) 2.9, the open Spanish dictionary. | [GPL-3.0-or-later](../../../../LICENSES/GPL-3.0-or-later.txt) |
| `words_ar.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_he.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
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

`python3 tools/build_word_list_es.py` writes `words_es.txt` and `words_es.json` (the entry that Settings, Third-party
licences shows, with the dictionary's licence statement and credits). `--check` confirms the committed files match.
The script takes:

- The expanded forms of RLA-ES 2.9 (`es.dic` and `es.aff`, the dictionary LibreOffice uses for Spanish). Hunspell
  stores stems and affix rules; `tools/hunspell_lib.py` applies them. The productive prefixes (*des-*, *in-*, *re-*)
  are applied, because RLA-ES puts them only on the stems that take them (*incierto*, *deshora*).
- Lower-case words only, which leaves out proper nouns and capitalised abbreviations.
- Words that the Spanish tiles can spell, 2 to 9 tiles long, where *ñ* is a tile of its own and *á é í ó ú ü* are their
  plain vowels. Hyphenated words and words with an apostrophe are left out. Accents are kept in the list.

It leaves out verbs with pronouns attached (*hacerlo*, *dámelo*, *comiéndose*): RLA-ES gives them flags of their own,
every one of whose rules adds *me, te, se, lo, la, le, nos, os* or a plural of them, so the script takes those flags off
the stems before it expands (11,927 words). Spanish word games do not accept these forms. A few such forms are
stems in `es.dic` itself (*dame*, *dime*, *hazme*) and stay.

It then removes what is not a word: entries with no vowel (*kg*, *pts*), Roman numerals other than *di*, *mi*, *vi* and
*xi*, and a short list of abbreviations found by reading the two- and three-letter words (*etc*, *sra*, *núm*, *pág*).
It also removes racial, ethnic and homophobic slurs with their feminines and plurals: *negrata*, *sudaca*, *gabacho*,
*charnego*, *moraco*, *maricón*, *mariposón*, *bujarrón*, *bollera*, *tortillera*, *travelo*, *sarasa*, *julandrón*, *joto*
and *marimacho* (only some of these are in RLA-ES). No Spanish list of these under a compatible licence exists (LDNOOBW is
a list of profanity that holds everyday words such as *infierno* and *sexo*), so this one is short and was written for
this filter. Swear words stay. A native speaker should review it, and the words of four or more letters, which were not
read one by one for abbreviations.

The words are what a spelling checker accepts: rare, regional (*voseo* forms such as *aposentás*) and generated
forms are in it.

RLA-ES is offered under the GPL-3.0-or-later, the LGPL-3.0-or-later or the MPL-1.1, to choose from. This project uses
the GPL. The dictionary's licence statement and credits are in `words_es.json` and appear in the app. The text is
[`LICENSES/GPL-3.0-or-later.txt`](../../../../LICENSES/GPL-3.0-or-later.txt).

## The Arabic list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Hebrew list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Yiddish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).
