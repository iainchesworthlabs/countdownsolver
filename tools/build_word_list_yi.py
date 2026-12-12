#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the Yiddish word list, and its licence entry, from the YIVO Yiddish spell checker.

    python3 tools/build_word_list_yi.py [--archive FILE] [--check]

Without --archive the extension is downloaded from the LibreOffice extensions site. Either way its
SHA-256 has to match, and its files are read from the archive without being unpacked or run. --check
writes nothing and fails if a committed file differs from what the archive produces.

The address of the extension does not name its version, so the SHA-256 is what pins it: if the
author publishes a new file there, the download fails until the new one is reviewed.

The filter is described in apps/countdownsolver/resources/dictionary/README.md. Changing it, or the
release, changes the game's answers.
"""

from __future__ import annotations

import collections
import io
import sys
import unicodedata
import xml.etree.ElementTree as ElementTree
import zipfile
from collections.abc import Mapping
from pathlib import Path

# The isolated mode (python3 -I) leaves out the script's own folder.
sys.path.insert(0, str(Path(__file__).resolve().parent))

import word_list_lib as lib  # noqa: E402

PAGE = "https://extensions.libreoffice.org/extensions/yiddish-spell-checker-yivo"
URL = "https://extensions.libreoffice.org/assets/downloads/z/jidysz-net-ooo-spellchecker.oxt"
SHA256 = "2f0f6eca6ec619bb5be9b18cf1c1746cb96750b6236557db08187911cd342aac"

DICTIONARY = "dictionaries/yi.dic"
DESCRIPTION = "description.xml"
LICENCE_TEXT = "LICENSE.txt"

# How the Yiddish tiles fold, as in libs/solver/src/letters/alphabet.cpp: the 22 Hebrew letters,
# with the final forms as their ordinary letters, and three ligature letters that are two tiles
# each. The game drops the points (U+0591 to U+05C7) before it reads a word, and nothing else.
# This list writes the ligatures as the two letters, which are the same tiles, and drops the
# points, so a word the dictionary spells in two ways with points becomes one. The maqaf (U+05BE),
# which is inside the range the game drops, joins the words of a compound, so an entry with one is
# two words and is left out, as is any entry with a character that is not a letter or a point
# (the geresh of an abbreviation, a digit, an underscore).
LETTERS = frozenset(chr(code) for code in range(0x05D0, 0x05EB))
POINTS = frozenset(chr(code) for code in range(0x0591, 0x05C8))
MAQAF = "־"
LIGATURES = {"װ": "וו", "ױ": "וי", "ײ": "יי"}

# The rack is nine tiles; two is the shortest word the app can show.
MIN_TILES, MAX_TILES = 2, 9

# Proper names that the dictionary lists, found by looking for the countries, capitals, large
# cities, biblical figures and given names that a Yiddish text names most. Hebrew script has no
# capitals, so the dictionary does not mark them and no rule finds the others: a person who
# reads Yiddish should review the list. Names that are also ordinary words (adam, tamar, yoyne)
# are not here.
PROPER_NAMES = frozenset(
    (
        # Countries, continents and regions.
        "פוילן רוסלאנד אוקראינע ליטע לעטלאנד דייטשלאנד פראנקרייך ענגלאנד אמעריקע ישראל רומעניע"
        " ספרד איטאליע טערקיי אפריקע אייראפע קאנאדע מעקסיקע ארגענטינע סיביר ליביע סערביע"
        " בעסאראביע ארגענטינע בראזיל קובא אינדיע טשיינע יאפאן מצרים בבל אשור כנען סיביר"
        # Cities, rivers and towns.
        " ירושלים ווארשע ווילנע לובלין קראקע בערלין פאריז לאנדאן ברוקלין פראג בודאפעשט קיעוו"
        " מינסק מאסקווע בריסק ראדאמסק אוישוויץ ווייסל יארדן"
        # Biblical figures and given names.
        " משה אהרן אברהם יצחק יעקב יוסף שמואל רחל לאה שרה רבקה מרים אסתר יאנקל מענדל שמעון"
        " יהודה ראובן בנימין עשיו דינה נעמי חנה יוחנן מיכאל גבריאל רפאל אליהו יאלקע"
        # Historical figures.
        " סטאלין היטלער סאקראטעס"
    ).split()
)

# Racial and ethnic slurs to remove. None: no Yiddish list of them exists under a compatible
# licence, and this list was not written. Swear words stay. A Yiddish speaker should review it.
SLURS: frozenset[str] = frozenset()


def plain(entry: str) -> str | None:
    """The entry as the list writes it, or None if it cannot be a word of the list."""
    if MAQAF in entry:
        return None
    composed = unicodedata.normalize("NFC", entry)
    word = "".join(LIGATURES.get(c, c) for c in composed if c not in POINTS)
    return word if word and all(c in LETTERS for c in word) else None


def select(text: str, stats: collections.Counter[str] | None = None) -> list[str]:
    """The words of yi.dic that the list keeps, sorted. `stats` counts what each rule removed."""
    stats = collections.Counter() if stats is None else stats
    entries = [line for line in text.split("\n")[1:] if line.strip()]  # the first line is a count
    words: set[str] = set()
    for entry in entries:
        stats["entries read"] += 1
        if MAQAF in entry:
            stats["with a maqaf (a compound)"] += 1
            continue
        word = plain(entry)
        if word is None:
            stats["with a character that is not a Yiddish letter"] += 1
        elif not MIN_TILES <= len(word) <= MAX_TILES:
            stats["shorter than 2 or longer than 9 letters"] += 1
        elif word in PROPER_NAMES:
            stats["proper names"] += 1
        elif word in SLURS:
            stats["slurs"] += 1
        else:
            words.add(word)
    stats["words kept (without repeats)"] = len(words)
    return sorted(words)


def build(data: bytes) -> Mapping[Path, str]:
    with zipfile.ZipFile(io.BytesIO(data)) as archive:
        dictionary = archive.read(DICTIONARY).decode("utf-8")
        description = ElementTree.fromstring(archive.read(DESCRIPTION))
        licence_text = archive.read(LICENCE_TEXT).decode("utf-8")
    if "GNU GENERAL PUBLIC LICENSE" not in licence_text or "Version 3, 29 June 2007" not in licence_text:
        sys.exit(f"{LICENCE_TEXT} in the archive is not the GNU General Public License, version 3")
    ns = {"d": "http://openoffice.org/extensions/description/2006"}
    name = description.findtext("d:display-name/d:name", namespaces=ns) or ""
    version_element = description.find("d:version", ns)
    version = version_element.get("value", "") if version_element is not None else ""
    publisher = description.findtext("d:publisher/d:name", namespaces=ns) or ""
    if not (name and version and publisher):
        sys.exit(f"{DESCRIPTION} in the archive no longer names the extension, version and publisher")
    words_text = lib.words_text(select(dictionary))

    notice = "\n\n".join(
        (
            f"{name}, version {version}, by {publisher} of the ייִדיש לעבט project (http://jidysz.net/),"
            f" from the LibreOffice extension at {PAGE}.",
            "The extension's page says: \"The Yiddish spell checker (YIVO) was created and is"
            " actualised by Simcha Taub of the ייִדיש לעבט project. [...] First versions of the"
            " spell checker, which were unnumbered and weren't widely spread, were based partly on"
            " Raphael A. Finkel's MySpell dictionary available under LGPLv2+, GPLv2+ or MPLv1.1"
            " licenses. [...] Each of them is available under double licenses: GPLv3+ and Creative"
            ' Commons BY-SA 3.0."',
            f"The extension holds the text of the GNU General Public License, version 3 ({LICENCE_TEXT}),"
            " and has no copyright notice of its own. This app uses the dictionary under the GNU"
            " General Public License, version 3 or later (https://www.gnu.org/licenses/gpl-3.0.html),"
            " the first of the two licences.",
            "The list in this app was made from the dictionary, yi.dic, by keeping the words that the"
            " Yiddish tiles can spell, 2 to 9 letters. The points are removed (so words that differ"
            " only in them become one), the ligature letters are written as two letters, and"
            " compounds with a hyphen, entries with any other character and a short list of proper"
            f" names are left out. The unmodified extension is at {URL}.",
        )
    )
    entry = lib.licence_json(
        name="YIVO Yiddish spell checker, the Yiddish word list",
        version=version,
        summary=(
            "The Yiddish word list: Simcha Taub's YIVO spelling dictionary, filtered for the"
            " game's tiles."
        ),
        copyright="Simcha (Simche) Taub and contributors, with words from Raphael A. Finkel's dictionary.",
        licence_name="GNU General Public License, version 3 or later",
        licence_url="https://www.gnu.org/licenses/gpl-3.0.html",
        notice=notice,
    )
    return {lib.words_path("yi"): words_text, lib.licence_path("yi"): entry}


def main() -> int:
    return lib.main(__doc__.splitlines()[0], URL, SHA256, build)


if __name__ == "__main__":
    sys.exit(main())
