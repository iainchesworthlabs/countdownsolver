#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the Arabic word list, and its licence entry, from the Ayaspell Arabic dictionary.

    python3 tools/build_word_list_ar.py [--archive FILE] [--check]

Without --archive the release is downloaded from SourceForge. Either way its SHA-256 has to match,
and its files are read from the archive without being unpacked or run. --check writes nothing and
fails if a committed file differs from what the archive produces.

The filter is described in apps/countdownsolver/resources/dictionary/README.md. Changing it, or the
release, changes the game's answers.
"""

from __future__ import annotations

import collections
import io
import re
import sys
import unicodedata
import zipfile
from collections.abc import Iterable, Mapping
from pathlib import Path

# The isolated mode (python3 -I) leaves out the script's own folder.
sys.path.insert(0, str(Path(__file__).resolve().parent))

import word_list_lib as lib  # noqa: E402

VERSION = "3.5 (2014-11-08)"
URL = "https://sourceforge.net/projects/ayaspell/files/hunspell-ar_3.5.2014-11-08.zip/download"
SHA256 = "966faf94e7d05d52e9afdd20b266e28932edf5b32fe26aa83d554d6a2c6021ea"

DICTIONARY = "ar.dic"
AFFIXES = "ar.aff"
NOTICE_FILES = ("COPYING", "AUTHORS", "README-en")

# ar.dic is five dictionaries joined together, each introduced by a line of colons, its own file
# name, and another line of colons. Only two are kept whole: the particles and the verbs, which the
# dictionary already lists in every conjugated form. "names.dic" holds the nouns, but it starts with
# the continents, countries, capitals and people (up to the heading below) and ends with the
# authors' own names (from the line of five hash marks). "stopwords.dic" is function words with
# clitics already attached, and "Condidate3.4.dic" is proper names.
SEPARATOR = "::::::::::::::"
KEEP_WHOLE = frozenset({"tools.dic", "verb.huns.dic"})
NOUNS = "names.dic"
NOUNS_START = "####" + "الأسماء" + "####"  # ####الأسماء####
NOUNS_END = "#####"

# The Arabic tiles, as in libs/solver/src/letters/alphabet.cpp: the 28 letters, and the ta marbuta
# as a tile of its own. Hamza on its own, alef with hamza or madda, and alef wasla are the alef;
# hamza on waw is waw; hamza on yaa and alef maksura are yaa. Anything else (hyphen, digits,
# Latin letters, tatweel) cannot be played.
LETTERS = frozenset(
    "ءآأؤإئابةتثجحخد"
    "ذرزسشصضطظعغفقكل"
    "منهوىيٱ"
)
# The game drops tashkeel (U+064B to U+065F) and the superscript alef (U+0670) before it reads a
# word. The tatweel (U+0640) is a stretch of the line, not a letter.
MARKS = frozenset(chr(c) for c in range(0x064B, 0x0660)) | {chr(0x0670), chr(0x0640)}

# Every letter is one tile; the rack is nine tiles, and two is the shortest word the app can show.
MIN_TILES, MAX_TILES = 2, 9

# The nouns and adjectives carry flags for the endings that make their feminine, dual and plural
# forms. Of the dictionary's suffix classes only these six are applied: AA and AB (an alef with
# hamza above becomes one with hamza below), BA (the feminine, ending in ta marbuta), DA (the dual,
# -an, -ayn, -tan, -tayn), HA (the feminine plural, -at) and IA (the masculine plural, -un, -in). The
# others add pronouns (his, her, my ...) or are possessive forms. No flag that adds a prefix
# (wa-, fa-, bi-, li-, ka-, al- and their combinations) is applied, nor the endings that follow
# another (the rules' own continuation flags), and none is applied to the verbs or the particles.
INFLECTIONS = ("AA", "AB", "BA", "DA", "HA", "IA")

# Racial and ethnic slurs to remove. None: no Arabic list of them under a compatible licence was
# found, and the words that come to mind are also ordinary or historical words. Swear words stay.
# A native speaker should review the list, and this is where a short list would go.
SLURS: frozenset[str] = frozenset()


def sections(text: str) -> Iterable[tuple[str, list[str]]]:
    """The (file name, lines) of each dictionary in ar.dic, which starts with a word count."""
    name = None
    lines: list[str] = []
    rows = text.split("\n")
    i = 0
    while i < len(rows):
        if rows[i] == SEPARATOR and i + 2 < len(rows) and rows[i + 2] == SEPARATOR:
            if name is not None:
                yield name, lines
            name, lines = rows[i + 1], []
            i += 3
            continue
        if name is not None:
            lines.append(rows[i])
        i += 1
    if name is not None:
        yield name, lines


def entries(text: str, stats: collections.Counter[str]) -> Iterable[tuple[str, str, bool]]:
    """The (word, flags, is a noun) of each wanted entry. The notes after the flags are not used."""
    for name, lines in sections(text):
        if name == NOUNS:
            kept: list[str] = []
            inside = False
            for line in lines:
                if line == NOUNS_START:
                    inside = True
                elif line == NOUNS_END:
                    inside = False
                elif inside:
                    kept.append(line)
            stats["entries in the countries, capitals, people and authors' names"] += (
                sum(1 for line in lines if line and not line.startswith("#")) - len(kept)
            )
            lines = kept
        elif name not in KEEP_WHOLE:
            stats["entries in stopwords.dic and Condidate3.4.dic"] += sum(
                1 for line in lines if line and not line.startswith("#")
            )
            continue
        for line in lines:
            if line and not line.startswith("#"):
                # "word/flags<TAB>notes"; there is no slash or tab in a word.
                word, _, flags = line.split("\t", 1)[0].partition("/")
                yield word, flags, name == NOUNS


Rule = tuple[str, str, re.Pattern[str]]


def inflections(aff_text: str) -> tuple[list[str], dict[str, list[Rule]]]:
    """The dictionary's table of flag sets (AF), and the (strip, add, condition) rules of the
    suffix classes in INFLECTIONS. The flags are two letters long (FLAG long), and ar.dic names a
    flag set by its number in the table, counted from 1."""
    aliases = [""]
    rules: dict[str, list[Rule]] = {name: [] for name in INFLECTIONS}
    header_seen = False
    for line in aff_text.split(chr(10)):
        fields = line.split("#", 1)[0].split()
        if not fields:
            continue
        if fields[0] == "AF" and len(fields) == 2:
            if header_seen:
                aliases.append(fields[1])
            header_seen = True  # the first AF line is the count
        elif fields[0] == "SFX" and fields[1] in rules and len(fields) >= 5:
            strip = "" if fields[2] == "0" else fields[2]
            add = fields[3].split("/", 1)[0]  # what follows a slash is a continuation, not used
            add = "" if add == "0" else add
            rules[fields[1]].append((strip, add, re.compile(fields[4] + "$")))
    return aliases, rules


def inflected(word: str, flags: str, aliases: list[str], rules: dict[str, list[Rule]]) -> set[str]:
    """The word and its forms under the INFLECTIONS suffix classes that its flags name."""
    forms = {word}
    if not flags.isdigit() or int(flags) >= len(aliases):
        return forms
    flag_set = aliases[int(flags)]
    for name in (flag_set[i : i + 2] for i in range(0, len(flag_set), 2)):
        for strip, add, condition in rules.get(name, ()):
            if condition.search(word) and word.endswith(strip):
                forms.add(word[: len(word) - len(strip)] + add)
    return forms


def select(text: str, aff_text: str, stats: collections.Counter[str] | None = None) -> list[str]:
    """The words of ar.dic that the list keeps, sorted. `stats` counts what each rule removed."""
    stats = collections.Counter() if stats is None else stats
    aliases, rules = inflections(aff_text)
    words: set[str] = set()
    candidates: list[str] = []
    for entry, flags, is_noun in entries(text, stats):
        stats["entries read"] += 1
        forms = inflected(entry, flags, aliases, rules) if is_noun else {entry}
        stats["extra forms from the noun endings"] += len(forms) - 1
        candidates.extend(forms)
    for entry in candidates:
        word = "".join(c for c in unicodedata.normalize("NFC", entry) if c not in MARKS)
        if not word or any(c not in LETTERS for c in word):
            stats["with a character that is not an Arabic letter"] += 1
        elif not MIN_TILES <= len(word) <= MAX_TILES:
            stats["shorter than 2 or longer than 9 letters"] += 1
        elif word in SLURS:
            stats["slurs"] += 1
        else:
            words.add(word)
    stats["words kept (without repeats)"] = len(words)
    return sorted(words)


def build(data: bytes) -> Mapping[Path, str]:
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        dictionary = archive.read(DICTIONARY).decode("utf-8")
        affixes = archive.read(AFFIXES).decode("utf-8")
        notices = [archive.read(name).decode("utf-8").strip() for name in NOTICE_FILES]
    words_text = lib.words_text(select(dictionary, affixes))

    notice = "\n\n".join(
        (
            "Ayaspell, the Arabic dictionary for Hunspell, release 3.5 (2014-11-08)."
            " Site: http://ayaspell.sourceforge.net/",
            *(f"--- {name} ---\n{text}" for name, text in zip(NOTICE_FILES, notices)),
            "Ayaspell is available under any of three licences, as COPYING above says: the GNU"
            " General Public License version 2 or later, the GNU Lesser General Public License"
            " version 2.1 or later, or the Mozilla Public License 1.1 or later. This app uses it"
            " under the GNU General Public License, version 2 or later"
            " (https://www.gnu.org/licenses/old-licenses/gpl-2.0.html), and the app is under"
            " version 3 or later of the same licence.",
            "The list in this app was made from the dictionary above, ar.dic, by keeping the"
            " particles, the verbs in all their conjugated forms and the common nouns with their"
            " feminine, dual and plural endings, and"
            " leaving out its countries, capitals and people, its proper names and its"
            " function words with a prefix attached. No other affix rule is applied: no pronoun"
            " endings and no prefixes. Marks"
            " and the tatweel are removed, and the words that remain are those that the Arabic"
            " tiles can spell, 2 to 9 letters. The unmodified dictionary is at"
            f" {URL}.",
        )
    )
    entry = lib.licence_json(
        name="Ayaspell, the Arabic word list",
        version=VERSION,
        summary=(
            "The Arabic word list: the Ayaspell spelling dictionary, filtered for the game's"
            " tiles."
        ),
        copyright="2006-2008 Mohamed Kebdani and contributors (Ayaspell).",
        licence_name="GNU General Public License, version 2 or later",
        licence_url="https://www.gnu.org/licenses/old-licenses/gpl-2.0.html",
        notice=notice,
    )
    return {lib.words_path("ar"): words_text, lib.licence_path("ar"): entry}


def main() -> int:
    return lib.main(__doc__.splitlines()[0], URL, SHA256, build)


if __name__ == "__main__":
    sys.exit(main())
