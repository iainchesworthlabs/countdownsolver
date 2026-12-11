# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt`, `words_de.txt`, `words_es.txt`, `words_ar.txt`, `words_he.txt`, `words_yi.txt` | a few hundred each | Short lists the repository has carried since the languages were added, to give each language a working game. | GPL-3.0-or-later |

A person can use their own list instead: see [Getting started](../../../../docs/getting-started.md#using-your-own-word-list).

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
