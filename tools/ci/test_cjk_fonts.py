# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""The web version's Japanese and Chinese fonts have every character that the app shows.

When this fails after a change to a translation, run tools/build_cjk_fonts.py.
"""

import struct
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import build_cjk_fonts as fonts  # noqa: E402


def characters_of(path):
    """The code points that a TrueType file maps to a glyph (its format 4 and 12 cmap tables)."""
    data = path.read_bytes()
    count = struct.unpack_from(">H", data, 4)[0]
    tables = {data[12 + 16 * i:16 + 16 * i]: struct.unpack_from(">I", data, 20 + 16 * i)[0] for i in range(count)}
    cmap = tables[b"cmap"]
    found = set()
    for i in range(struct.unpack_from(">H", data, cmap + 2)[0]):
        at = cmap + struct.unpack_from(">I", data, cmap + 8 + 8 * i)[0]
        kind = struct.unpack_from(">H", data, at)[0]
        if kind == 12:
            for group in range(struct.unpack_from(">I", data, at + 12)[0]):
                first, last, _ = struct.unpack_from(">III", data, at + 16 + 12 * group)
                found.update(range(first, last + 1))
        elif kind == 4:
            segments = struct.unpack_from(">H", data, at + 6)[0] // 2
            ends = struct.unpack_from(f">{segments}H", data, at + 14)
            starts = struct.unpack_from(f">{segments}H", data, at + 16 + 2 * segments)
            for first, last in zip(starts, ends):
                found.update(range(first, last + 1))
    return found - {0xFFFF}


class CjkFonts(unittest.TestCase):
    def test_each_font_covers_its_translation(self):
        for font in fonts.FONT_LIST:
            with self.subTest(font=font.output):
                present = characters_of(fonts.FONTS / font.output)
                needed = fonts.translation_characters(font.language)
                self.assertGreater(len(needed), 300)
                missing = needed - present
                self.assertEqual("".join(map(chr, sorted(missing))), "")

    def test_the_two_fonts_cover_the_language_names(self):
        present = set().union(*(characters_of(fonts.FONTS / font.output) for font in fonts.FONT_LIST))
        self.assertEqual([c for c in fonts.LANGUAGE_NAMES if ord(c) not in present], [])

    def test_each_font_covers_everyday_text(self):
        for font, text in zip(fonts.FONT_LIST, ("さくら カタカナ 山田太郎、花子。", "王小明，李华。你好！")):
            with self.subTest(font=font.output):
                present = characters_of(fonts.FONTS / font.output)
                self.assertEqual([c for c in text if c != " " and ord(c) not in present], [])


if __name__ == "__main__":
    unittest.main()
