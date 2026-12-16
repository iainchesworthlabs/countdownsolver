# Word lists

One list per language, `words_<code>.txt`, one word per line, embedded in the app as a resource.

| File | Words | Origin | Licence |
|---|---|---|---|
| `words_en.txt` | about 140,000 | Generated from [SCOWL](http://wordlist.aspell.net/) 2020.12.07. | [`LicenseRef-SCOWL`](../../../../LICENSES/LicenseRef-SCOWL.txt) |
| `words_fr.txt` | about 237,000 | Generated from the [Dicollecte](https://grammalecte.net/) French dictionary 7.7 (`fr-classique`). | [MPL-2.0](../../../../LICENSES/MPL-2.0.txt) |
| `words_de.txt` | about 211,000 | Generated from [enz/german-wordlist](https://github.com/enz/german-wordlist), tag `tanglet-20260903`. | [CC0-1.0](../../../../LICENSES/CC0-1.0.txt) |
| `words_es.txt` | about 269,000 | Generated from [RLA-ES](https://github.com/sbosio/rla-es) 2.9, the open Spanish dictionary. | [GPL-3.0-or-later](../../../../LICENSES/GPL-3.0-or-later.txt) |
| `words_ar.txt` | about 352,000 | Generated from the [Ayaspell](http://ayaspell.sourceforge.net/) Arabic dictionary 3.5 (`ar.dic`). | [GPL-2.0-or-later](../../../../LICENSES/GPL-2.0-or-later.txt) |
| `words_he.txt` | about 434,000 | Generated from the word forms of [Hspell](https://hspell.sourceforge.net/) 1.4. | [AGPL-3.0-only](../../../../LICENSES/AGPL-3.0-only.txt) |
| `words_yi.txt` | about 46,500 | Generated from Simcha Taub's [YIVO Yiddish spell checker](https://extensions.libreoffice.org/extensions/yiddish-spell-checker-yivo) 0.0.3. | [GPL-3.0-or-later](../../../../LICENSES/GPL-3.0-or-later.txt) |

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

`python3 tools/build_word_list_yi.py` writes `words_yi.txt` and `words_yi.json` (the entry that Settings, Third-party
licences shows, with the licence statement and the authors). `--check` confirms the committed files match. The
script takes:

- The words of `yi.dic` in the LibreOffice extension for the YIVO Yiddish spell checker, version 0.0.3 by Simcha
  Taub. It is a flat list of words with no affix rules, in the standard YIVO spelling.
- Words that the Yiddish tiles can spell, 2 to 9 letters. The points (pasekh, komets, dagesh, rafe, shin dot) are
  removed, as the game ignores them, so words that differ only in them become one. The ligature letters *ײ*, *ױ* and
  *װ* are written as two letters, which are the same tiles. Compounds joined with a maqaf (U+05BE) are left out,
  because the game ignores that mark and would join the two words; so is any entry with a digit, a geresh or
  gershayim (an abbreviation) or another character that is not a letter.
- It then removes 84 proper names, from a short list in the script: countries, large cities, rivers, biblical figures,
  given names and a few historical figures. Hebrew script has no capitals, so the dictionary does not mark names and no
  rule finds the rest; the names of smaller towns and many given names remain.

No slurs are removed. No Yiddish list of them exists under a compatible licence, and none was written for this list.
Swear words stay. A person who reads Yiddish should review the list.

**This is a spelling checker's list, not a list of common words.** It holds the forms a speller must accept: verbs with
every prefix and ending, participles as adjectives with every case ending, and words with a clitic attached
(*שטירכעסטו*). Many are rare or unfamiliar. It follows the YIVO standard, so words in other spellings (the Hasidic
or Soviet ones) are not in it, and some words the old placeholder had, such as *בוימער* and *שווין*, are not.

The list is under the GNU General Public License, version 3 or later. The extension's distribution page says it is
"available under double licenses: GPLv3+ and Creative Commons BY-SA 3.0", and the app uses the first. The file itself
has no licence header or copyright notice, only the text of the GPL version 3, so the owner should ask the author to
confirm the licence in writing. The extension was first based partly on Raphael A. Finkel's MySpell dictionary
(LGPLv2+, GPLv2+ or MPLv1.1). The extension's address does not name its version, so the script pins the file by its
SHA-256; if the author publishes a new file there, the download fails until it is reviewed. The notice is in
`words_yi.json` and appears in the app.
