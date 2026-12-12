#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the Spanish word list, and its licence entry, from RLA-ES, the open Spanish dictionary.

    python3 tools/build_word_list_es.py [--archive FILE] [--check]

Without --archive the release is downloaded from GitHub. Either way its SHA-256 has to match, and
its files are read from the archive without being unpacked or run. --check writes nothing and fails
if a committed file differs from what the archive produces.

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

VERSION = "2.9"
URL = f"https://github.com/sbosio/rla-es/releases/download/v{VERSION}/es.oxt"
SHA256 = "b08a1a0e3e044697f63a67184f591f7e2c37bbb53bbfbb4780bcbd84929d6e8c"

DICTIONARY = "es"
# What the notice is made of, all inside the archive: the licence statement and the credits.
LICENCE_FILE = "LICENSE.md"
README = "README.txt"

# How the Spanish tiles fold, as in libs/solver/src/letters/alphabet.cpp: ñ is a tile of its own,
# the accented vowels and ü are their plain vowel, and anything else cannot be played.
FOLD = {c: c for c in "abcdefghijklmnopqrstuvwxyzñ"}
FOLD.update({"á": "a", "é": "e", "í": "i", "ó": "o", "ú": "u", "ü": "u"})

# The Spanish rack is nine tiles; two is the shortest word the app can show.
MIN_TILES, MAX_TILES = 2, 9

# RLA-ES gives the verb forms that carry pronouns (dámelo, hacerlo, comiéndose) flags of their own:
# the accented and symbol flags, none of whose rules adds anything but a pronoun. Stems lose those
# flags before expansion. The two plain letters that also end in a pronoun-like string make
# diminutives (-illa) and -ble words, and the flags that mix conjugations with a few pronoun-like
# endings (amemos, convierte) are not touched.
PRONOUN = re.compile(r"(?:me|te|se|lo|la|le|nos|os|los|las|les)$")

VOWELS = re.compile("[aeiouy]")
# SI prefixes with the units candela, lumen, lux and steradian, and Roman numerals, which the
# dictionary lists as words.
UNITS = re.compile(r"(?:da|[yzepgtmkhdcunfa])?(?:cd|lm|lx|sr)")
ROMAN = re.compile(r"m{0,3}(?:cm|cd|d?c{0,3})(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3})")
# Roman numerals that are also words (mi, vi, di, the letter xi).
ROMAN_WORDS = frozenset({"di", "dí", "mi", "mí", "vi", "xi"})
# Abbreviations and symbols that have a vowel and so pass the rule above, found by reading the
# dictionary's two- and three-letter words and its accented abbreviations (mín, núm).
NOT_WORDS = frozenset(
    """
    ad ap av ax ed ef ej et ib ob oc op pp ss
    adv art avd cgo cit cta cte dto etc fca fig fra gta hab hna hno imp ing izq lda ldo lic loc
    máx mín núm nro pág pta pza rdo rep rev rte sig sra sta sto tpo ufo vta vto xto
    """.split()
)
# Racial, ethnic and homophobic slurs, with their feminine and plural forms. This is a short list
# written for this filter, because no Spanish list of them under a compatible licence was found.
# Swear words stay. A native speaker should review it.
SLURS = re.compile(
    "|".join(
        (
            r"negrat(?:a|as|ón|ones)",
            r"negrot(?:a|as|e|es)",
            r"sudac(?:a|as|o|os)",
            r"gabach(?:o|os|a|as)",
            r"charneg(?:o|os|a|as)",
            r"morac(?:o|os|a|as)",
            r"maric(?:a|as|ón|ones|ona|onas|onazo|onazos)",
            r"mariposón|mariposones",
            r"bujarr(?:a|as|ón|ones)",
            r"boller(?:a|as)",
            r"tortiller(?:a|as)",
            r"travel(?:o|os)",
            r"sarasa|sarasas",
            r"julandr(?:ón|ones)",
            r"jot(?:o|os)",
            r"marimach(?:o|os)",
        )
    )
)


def tiles(word: str) -> str | None:
    """The word's tiles, or None if some letter has none."""
    folded = [FOLD.get(c) for c in word]
    return None if None in folded else "".join(folded)  # type: ignore[arg-type]


def keep(word: str) -> bool:
    if word != word.lower():
        return False  # a capital marks a proper noun or an abbreviation
    folded = tiles(word)
    if folded is None or not MIN_TILES <= len(folded) <= MAX_TILES:
        return False
    if not VOWELS.search(folded) or UNITS.fullmatch(folded) or word in NOT_WORDS:
        return False
    if ROMAN.fullmatch(folded) and word not in ROMAN_WORDS:
        return False
    return not SLURS.fullmatch(word)


def pronoun_flags(aff_text: str) -> frozenset[str]:
    """The suffix flags of the verb forms that carry a pronoun (see PRONOUN)."""
    suffixes = hunspell_lib.parse_affixes(aff_text).suffixes
    return frozenset(
        flag
        for flag, rules in suffixes.items()
        if not flag.isascii() and all(PRONOUN.search(rule.add) for rule in rules)
    )


def without_flags(dic_text: str, flags: frozenset[str]) -> str:
    """The .dic text with the given single-character flags taken off every stem."""
    lines = []
    for line in dic_text.splitlines():
        stem, slash, rest = line.partition("/")
        if slash:
            kept = "".join(c for c in rest.split(" ")[0] if c not in flags)
            line = f"{stem}/{kept}" if kept else stem
        lines.append(line)
    return "\n".join(lines)


def build(data: bytes) -> Mapping[Path, str]:
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        read = lambda name: archive.read(name).decode("utf-8")  # noqa: E731
        dic, aff = read(f"{DICTIONARY}.dic"), read(f"{DICTIONARY}.aff")
        licence = read(LICENCE_FILE)
        readme = read(README)
    forms = hunspell_lib.expand(without_flags(dic, pronoun_flags(aff)), aff)
    # Only composed: a capital marks a proper noun or an abbreviation, which keep() drops.
    words = {unicodedata.normalize("NFC", form) for form in forms}
    words_text = lib.words_text(word for word in words if keep(word))

    # The licence statement and the readme, which names the author and the contributors, go in whole.
    notice = "\n\n".join(
        (
            licence.strip(),
            readme.strip(),
            "The list in this app was made from the dictionary above (version 2.9, es.dic and es.aff)"
            " by expanding its affix rules, leaving out the verb forms that carry a pronoun,"
            " keeping lower-case words that the Spanish tiles can spell (2 to 9 letters, with ñ and"
            " the accented vowels), and removing abbreviations, symbols, Roman numerals and slurs."
            " It is used under the GNU General Public License, version 3 or later"
            " (https://www.gnu.org/licenses/gpl-3.0.html), which the dictionary offers as one of its"
            f" three licences. The unmodified dictionary is at {URL}.",
        )
    )
    entry = lib.licence_json(
        name="RLA-ES, the Spanish word list",
        version=VERSION,
        summary=(
            "The Spanish word list: the RLA-ES spelling dictionary, expanded and filtered for the"
            " game's tiles."
        ),
        copyright="Diccionario para corrección ortográfica en español (RLA-ES), Santiago Bosio and contributors.",
        licence_name="GNU General Public License, version 3 or later",
        licence_url="https://www.gnu.org/licenses/gpl-3.0.html",
        notice=notice,
    )
    return {lib.words_path("es"): words_text, lib.licence_path("es"): entry}


def main() -> int:
    return lib.main(__doc__.splitlines()[0], URL, SHA256, build)


if __name__ == "__main__":
    sys.exit(main())
