# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_de.txt` | about 211,000 | Generated from [enz/german-wordlist](https://github.com/enz/german-wordlist), tag `tanglet-20260903`. | [CC0-1.0](../../../../LICENSES/CC0-1.0.txt) |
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

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The German list

`python3 tools/build_word_list_de.py` writes `words_de.txt` and `words_de.json` (the entry that Settings, Third-party
licences shows, with the repository's README and licence text). `--check` confirms the committed files match. The script
takes:

- The words of [enz/german-wordlist](https://github.com/enz/german-wordlist), tag `tanglet-20260903`: a list made for
  word games (it is Tanglet's). It follows the rules of Scrabble: it leaves out names, proper nouns, place names,
  abbreviations, archaic words and outdated spellings. It lists every inflected form, so no affix rules are needed.
- Lower case. The source capitalises nouns, and the game plays lower case, so each word is lower-cased and the repeats
  are removed. A word with a character that is not a tile (*é*, *ç*, a hyphen) is left out whole, not shortened.
- Words that the German tiles can spell, 2 to 9 tiles long. The tiles are *a* to *z* and *ä*, *ö* and *ü*, each its own
  tile. *ß* has no tile and takes two, as *ss*, so *straße* is seven tiles. Words keep their umlauts and *ß* as written,
  and are in the composed form (NFC).

It then removes *pkw*, an abbreviation, and racial, ethnic and homophobic slurs with their other forms: *neger* (and
*negerin*, *negerkuss* and the rest of that family), *nigger*, *kanake*, *kanacke*, *zigeuner*, *itaker*, *polack*,
*tschusch* and *itzig*. No German list of these under a compatible licence was found. LDNOOBW's German list (CC BY
4.0, 66 entries) is broad profanity and holds ordinary words such as *nackt*, *penis* and *rosette*, so it cannot
serve as a slur filter. This list is short and was written for this filter. Swear words stay. A native speaker should
review it.

What the filter cannot do: the source's rules are its own, and some names and rare words get through (a lower-cased
place or surname that is also a word). Rare inflections are in, because the source prefers a word too many to one too
few.

The list is under CC0 1.0, which asks for nothing. Its notice, with the repository's licence text, is in
`words_de.json` and appears in the app. The text is [`LICENSES/CC0-1.0.txt`](../../../../LICENSES/CC0-1.0.txt).
**Open item:** the repository does not say where its first words came from (its first commit, in February 2017, already
holds the list, and it says only that words are checked against Duden Online and German Wiktionary). The list is a
collection of word forms, which copyright does not usually protect, but the claim cannot be checked.

## The Spanish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Arabic list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Hebrew list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Yiddish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).
