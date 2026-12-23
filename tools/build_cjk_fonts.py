#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the Japanese and Chinese fonts of the web version from Noto Sans JP and Noto Sans SC.

    pip install fonttools==4.69.1
    python3 tools/build_cjk_fonts.py [--source DIR]

A browser gives Qt no system fonts, so the web version carries its own (docs/web.md). The whole
fonts are 27 MB. Each subset has one weight and these characters:

- the everyday characters of the national standard: JIS X 0208 level 1, or GB 2312 level 1, with
  the kana, punctuation and symbols of the same standard. They cover the names that players type;
- every character of the app's translation into the language;
- both languages' own names, for the language list in Settings (Noto Sans JP has no 简, so that one
  always comes from the other font).

The fonts are downloaded from a fixed commit of google/fonts, or read from DIR, and their SHA-256
has to match. tools/ci/test_cjk_fonts.py checks that the committed files cover the translations.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import sys
import urllib.request
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FONTS = ROOT / "apps/countdownsolver/resources/fonts"
TRANSLATIONS = ROOT / "apps/countdownsolver/translations"
SOURCE = "https://raw.githubusercontent.com/google/fonts/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl/"

# Between Barlow's Medium (body text) and Bold (headings): one weight serves both.
WEIGHT = 600
LANGUAGE_NAMES = "日本語简体中文"
# Where the characters outside the Latin script start: general punctuation and what follows it.
FIRST_CHARACTER = 0x2000


@dataclass(frozen=True)
class Font:
    language: str
    family: str
    source: str
    sha256: str
    output: str
    encoding: str
    # The rows of the 94 by 94 table to take: symbols and kana, then the level 1 characters.
    rows: tuple[range, ...]


FONT_LIST = (
    Font("ja", "Noto Sans JP", "notosansjp/NotoSansJP%5Bwght%5D.ttf",
         "c2f3b4d463500a2ddcd3849cded1fceeb9fd6d1c32e6cbecd568453ba50fc68f",
         "NotoSansJP-Subset.ttf", "euc_jp", (range(1, 9), range(16, 48))),
    Font("zh_CN", "Noto Sans SC", "notosanssc/NotoSansSC%5Bwght%5D.ttf",
         "a3041811a78c361b1de50f953c805e0244951c21c5bd412f7232ef0d899af0da",
         "NotoSansSC-Subset.ttf", "gb2312", (range(1, 10), range(16, 56))),
)


def translation_characters(language: str) -> set[int]:
    """The characters outside the Latin script in the app's translation into `language`."""
    text = (TRANSLATIONS / f"countdown_{language}.ts").read_text(encoding="utf-8")
    return {ord(c) for c in text if ord(c) >= FIRST_CHARACTER}


def standard_characters(encoding: str, rows: tuple[range, ...]) -> set[int]:
    found = set()
    for row in (r for part in rows for r in part):
        for cell in range(1, 95):
            try:
                found.add(ord(bytes([0xA0 + row, 0xA0 + cell]).decode(encoding)))
            except UnicodeDecodeError:
                pass  # an empty cell of the table
    return found


def read_source(font: Font, folder: Path | None) -> bytes:
    if folder is not None:
        data = (folder / font.source.rsplit("/", 1)[1].replace("%5B", "[").replace("%5D", "]")).read_bytes()
    else:
        with urllib.request.urlopen(SOURCE + font.source, timeout=120) as response:
            data = response.read()
    digest = hashlib.sha256(data).hexdigest()
    if digest != font.sha256:
        sys.exit(f"{font.source}: SHA-256 is {digest}, expected {font.sha256}")
    return data


def build(font: Font, data: bytes) -> bytes:
    from fontTools import subset
    from fontTools.ttLib import TTFont
    from fontTools.varLib import instancer

    characters = (standard_characters(font.encoding, font.rows) | translation_characters(font.language)
                  | {ord(c) for c in LANGUAGE_NAMES})
    face = TTFont(io.BytesIO(data), recalcTimestamp=False)
    options = subset.Options()
    options.layout_features = ["ccmp", "kern", "locl", "palt"]
    options.hinting = False
    options.notdef_outline = True
    subsetter = subset.Subsetter(options)
    subsetter.populate(unicodes=characters)
    subsetter.subset(face)
    face = instancer.instantiateVariableFont(face, {"wght": WEIGHT})

    # The variable font is named for its lightest weight. The app looks for the family alone.
    names = face["name"]
    for record in list(names.names):
        if record.nameID in (16, 17, 21, 22, 25):
            names.removeNames(nameID=record.nameID)
    for name_id, value in ((1, font.family), (2, "Regular"), (4, font.family),
                           (6, font.family.replace(" ", "") + "-Subset")):
        names.setName(value, name_id, 3, 1, 0x409)
    face["OS/2"].usWeightClass = WEIGHT

    out = io.BytesIO()
    face.save(out)
    return out.getvalue()


def main() -> int:
    parser = argparse.ArgumentParser(description="Build the web version's Japanese and Chinese fonts.")
    parser.add_argument("--source", type=Path, help="a folder with the two variable fonts")
    folder = parser.parse_args().source
    for font in FONT_LIST:
        data = build(font, read_source(font, folder))
        (FONTS / font.output).write_bytes(data)
        print(f"{font.output}: {len(data)} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
