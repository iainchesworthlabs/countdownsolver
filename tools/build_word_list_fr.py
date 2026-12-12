#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the French word list, and its licence entry, from the Dicollecte French dictionary.

    python3 tools/build_word_list_fr.py [--archive FILE] [--check]

Without --archive the release is downloaded from grammalecte.net. Either way its SHA-256 has to
match, and its files are read from the archive without being unpacked or run. --check writes nothing
and fails if a committed file differs from what the archive produces.

The filter is described in apps/countdownsolver/resources/dictionary/README.md. Changing it, or the
release, changes the game's answers.
"""

from __future__ import annotations

import io
import re
import sys
import unicodedata
import zipfile
from collections.abc import Mapping
from pathlib import Path

# The isolated mode (python3 -I) leaves out the script's own folder.
sys.path.insert(0, str(Path(__file__).resolve().parent))

import hunspell_lib  # noqa: E402
import word_list_lib as lib  # noqa: E402

VERSION = "7.7"
URL = f"https://grammalecte.net/oxt/lo-oo-ressources-linguistiques-fr-v{VERSION}.oxt"
SHA256 = "9f679889ff60f787a06e74f271ed1b40d2fa0ee8cdd10ecbe56134cba9c71b05"

# The "classique" dictionary is the one its authors recommend: the usual spelling, with a few
# of the 1990 reform's spellings. The other two add the reform's or every variant.
DICTIONARY = "dictionaries/fr-classique"
README = "dictionaries/README_dict_fr.txt"

# How the French tiles fold, as in libs/solver/src/letters/alphabet.cpp: accents are ignored,
# and a ligature is two tiles. Anything else (hyphen, apostrophe, digits) cannot be played.
ACCENTED = {"àâáä": "a", "ç": "c", "éèêë": "e", "îï": "i", "ôö": "o", "ùûü": "u", "ÿ": "y"}
FOLD = {c: c for c in "abcdefghijklmnopqrstuvwxyz"}
FOLD.update({accent: base for accents, base in ACCENTED.items() for accent in accents})
FOLD.update({"œ": "oe", "æ": "ae"})

# The French rack is ten tiles; two is the shortest word the app can show.
MIN_TILES, MAX_TILES = 2, 10

VOWELS = re.compile("[aeiouy]")
# SI prefixes with the units candela, lumen, lux and steradian (kcd, mlx, ysr ...), which the
# dictionary lists as words.
UNITS = re.compile(r"(?:da|[yzepgtmkhdcunfa])?(?:cd|lm|lx|sr)")
ROMAN = re.compile(r"m{0,3}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3})")
# Roman numerals that are also words.
ROMAN_WORDS = frozenset({"ci", "dix", "li", "mi", "mix", "xi"})
# Abbreviations and symbols that have a vowel and so pass the rule above.
NOT_WORDS = frozenset(
    "ab ac ad ag al am av id op oz ua ud yd yg yl ym ys abc atm avr dpi env etc ibn".split()
)
# Racial, ethnic and homophobic slurs, with their feminine and plural forms. This is a short list
# written for this filter, because no French list of them under a compatible licence was found.
# Swear words stay. A native speaker should review it.
SLURS = re.compile(
    "|".join(
        (
            r"nègres?(?:se)?s?",
            r"négros?",
            r"bougnoules?",
            r"bicots?",
            r"youpin(?:e)?s?",
            r"chinetoques?",
            r"niakou[ée]s?",
            r"crouilles?",
            r"bamboulas?",
            r"boches?",
            r"ritals?",
            r"ritales?",
            r"métèques?",
            r"pédés?",
            r"tarlouzes?",
            r"tafioles?",
            r"gouines?",
        )
    )
)


def tiles(word: str) -> str | None:
    """The word's tiles, or None if some letter has none."""
    folded = [FOLD.get(c) for c in word]
    return None if None in folded else "".join(folded)  # type: ignore[arg-type]


def keep(word: str) -> bool:
    if len(word) < 2 or word != word.lower():
        return False  # one character (a ligature alone), or a capital: a proper noun or an abbreviation
    folded = tiles(word)
    if folded is None or not MIN_TILES <= len(folded) <= MAX_TILES:
        return False
    if not VOWELS.search(folded) or UNITS.fullmatch(folded) or word in NOT_WORDS:
        return False
    if ROMAN.fullmatch(folded) and word not in ROMAN_WORDS:
        return False
    return not SLURS.fullmatch(word)


def build(data: bytes) -> Mapping[Path, str]:
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        read = lambda name: archive.read(name).decode("utf-8")  # noqa: E731
        forms = hunspell_lib.expand(read(f"{DICTIONARY}.dic"), read(f"{DICTIONARY}.aff"))
        aff_header = read(f"{DICTIONARY}.aff").split("SET ", 1)[0]
        readme = read(README)
    # Only composed: a capital marks a proper noun or an abbreviation, which keep() drops.
    words = {unicodedata.normalize("NFC", form) for form in forms}
    words_text = lib.words_text(word for word in words if keep(word))

    notice = "\n\n".join(
        (
            aff_header.strip(),
            readme.strip(),
            "The list in this app was made from the dictionary above by expanding its affix rules,"
            " keeping lower-case words that the French tiles can spell (2 to 10 letters, accents"
            " and the ligatures œ and æ allowed), and removing abbreviations, symbols,"
            " Roman numerals and slurs. It is available under the same licence, the Mozilla Public"
            " License, version 2.0 (https://www.mozilla.org/MPL/2.0/). The unmodified dictionary"
            f" is at {URL}.",
        )
    )
    entry = lib.licence_json(
        name="Dicollecte, the French word list",
        version=VERSION,
        summary=(
            "The French word list: the Dicollecte spelling dictionary, expanded and filtered for"
            " the game's tiles."
        ),
        copyright="Dictionnaires orthographiques français, Olivier R. and contributors.",
        licence_name="Mozilla Public License, version 2.0",
        licence_url="https://www.mozilla.org/MPL/2.0/",
        notice=notice,
    )
    return {lib.words_path("fr"): words_text, lib.licence_path("fr"): entry}


def main() -> int:
    return lib.main(__doc__.splitlines()[0], URL, SHA256, build)


if __name__ == "__main__":
    sys.exit(main())
