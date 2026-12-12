# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_de.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_es.txt` | a few hundred | Hand-written placeholder (July 2026). No source recorded; being replaced. | Unconfirmed |
| `words_ar.txt` | about 352,000 | Generated from the [Ayaspell](http://ayaspell.sourceforge.net/) Arabic dictionary 3.5 (`ar.dic`). | [GPL-2.0-or-later](../../../../LICENSES/GPL-2.0-or-later.txt) |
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

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Arabic list

`python3 tools/build_word_list_ar.py` writes `words_ar.txt` and `words_ar.json` (the entry that Settings, Third-party
licences shows, with the dictionary's licence and authors). `--check` confirms the committed files match. The script
takes:

- The words of Ayaspell's `ar.dic`. `ar.dic` is five dictionaries joined together; the script keeps the particles,
  the verbs and the nouns, and leaves out the countries, capitals and people, the proper names, the authors' names and
  the function words that already have a prefix attached. The verbs are already listed in every conjugated form.
- For the nouns and adjectives, six of the dictionary's suffix classes from `ar.aff`: the feminine (*ة*, so *كبير* gives
  *كبيرة*), the dual (*-ان*, *-ين*, *-تان*, *-تين*), the feminine plural (*-ات*) and the masculine plural (*-ون*,
  *-ين*), with the dictionary's own spelling rules for stems that end in hamza, *ة*, *ى* or *ي*, and the alef with
  hamza above that takes hamza below. **Not applied:** every class that adds a pronoun (*-ه*, *-ها*, *-ك*, *-ني* ...) or a
  possessive form, every prefix (*و*, *ف*, *ب*, *ل*, *ك*, *ال* and their combinations), the endings the rules chain
  after another, and all of them for the verbs and particles. `tools/build_word_list_ar.py` has the six class names and
  reads their rules from the archive.
- Words that the Arabic tiles can spell, 2 to 9 letters. The marks (tashkeel, superscript alef) and the tatweel are
  removed first, and the word is composed (NFC). Hamza and alef variants are kept as written; the game treats them as
  the same tile. Entries with any other character are left out.

No slurs are removed. No Arabic list of them under a compatible licence exists (LDNOOBW's Arabic list is mostly
sexual terms, and holds ordinary words such as *ثدي*, breast), and the words that come to mind are also ordinary
or historical ones, so the script has an empty list where a short one would go. Swear words stay. A native speaker
should review the list.

**This is a spelling checker's list, not a list of common words.** Seven in ten of its words are verbs that the
dictionary generated by conjugating every verb for every person, and many are rare or unnatural forms
(*يبوئنان*, *استقطعنان*). The noun endings are applied to every noun and adjective the dictionary lets take them, so
some forms are real but unusual (a dual of an abstract noun, *متعاطفتين*). It validates plays well and is a poor guide
to what a person would think of.

The dictionary is available under the GPL version 2 or later, the LGPL version 2.1 or later, or the MPL 1.1 or
later. This app uses it under the GPL version 2 or later. Its notice and authors are in `words_ar.json` and appear in
the app. The text is [`LICENSES/GPL-2.0-or-later.txt`](../../../../LICENSES/GPL-2.0-or-later.txt).

## The Hebrew list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).

## The Yiddish list

A hand-written placeholder, to be replaced: see [word lists](../../../../docs/word-lists.md).
