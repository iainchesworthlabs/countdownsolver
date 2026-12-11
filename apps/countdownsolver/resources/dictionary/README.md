# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | about 237,000 | Generated from the [Dicollecte](https://grammalecte.net/) French dictionary 7.7 (`fr-classique`). | [MPL-2.0](../../../../LICENSES/MPL-2.0.txt) |
| `words_de.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_es.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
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

`python3 tools/build_word_list_fr.py` writes `words_fr.txt` and `words_fr.json` (the entry that Settings, Third-party
licences shows, with the dictionary's notice and the MPL-2.0 link). `--check` confirms the committed files match. The
script takes:

- The expanded forms of Dicollecte's `fr-classique` dictionary, its recommended one, which has the usual spelling
  and a few of the 1990 reform's. Hunspell stores stems and affix rules; `tools/hunspell_lib.py` applies them.
- Lower-case words only, which leaves out proper nouns and capitalised abbreviations.
- Words that the French tiles can spell, 2 to 10 tiles long, where accents are ignored and *œ* and *æ* are two tiles
  each. Hyphenated words and words with an apostrophe are left out. Accents are kept in the list.

It then removes what is not a word: entries with no vowel (*cd*, *http*), the SI prefixes with the units candela,
lumen, lux and steradian, Roman numerals other than *ci*, *dix*, *li*, *mi*, *mix* and *xi*, and a short list of
abbreviations. It also removes racial, ethnic and homophobic slurs with their plurals and feminines: *nègre*, *négro*,
*bougnoule*, *bicot*, *youpin*, *chinetoque*, *niakoué*, *crouille*, *bamboula*, *boche*, *rital*, *métèque*, *pédé*,
*tarlouze*, *tafiole* and *gouine*. No French list of these under a compatible licence exists (LDNOOBW is a list of
profanity that holds everyday words such as *baiser*), so this one is short and was written for this filter.
Swear words stay. A native speaker should review it.

Rare words are in the list because a spelling checker accepts them. Dicollecte is the dictionary LibreOffice and
Firefox use for French.

The dictionary is under the Mozilla Public License 2.0, which asks that its notice go with it and that the list stay
available under the same licence. The notice is in `words_fr.json` and appears in the app. The text is
[`LICENSES/MPL-2.0.txt`](../../../../LICENSES/MPL-2.0.txt).

## The German list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Spanish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Arabic list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Hebrew list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Yiddish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).
