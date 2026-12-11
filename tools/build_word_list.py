#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the English word list, and its licence notice, from SCOWL.

    python3 tools/build_word_list.py [--archive scowl-2020.12.07.tar.gz] [--check]

Without --archive the release is downloaded from SourceForge. Either way its SHA-256 has to
match, and its files are read from the archive without being unpacked or run. --check writes
nothing and fails if a committed file differs from what the archive produces.

The filter is described in apps/countdownsolver/resources/dictionary/README.md. Changing it, or the SCOWL
release, changes the game's answers.
"""

from __future__ import annotations

import argparse
import hashlib
import io
import re
import sys
import tarfile
import unicodedata
import urllib.request
from pathlib import Path

VERSION = "2020.12.07"
URL = f"https://downloads.sourceforge.net/wordlist/scowl-{VERSION}.tar.gz"
SHA256 = "5587667caa20c4891390c2d42dbb4d5c4c3f41bee77af1457ece3ba23fb859cc"

ROOT = Path(__file__).resolve().parent.parent
WORDS = ROOT / "apps/countdownsolver/resources/dictionary/words_en.txt"
NOTICE = ROOT / "LICENSES/LicenseRef-SCOWL.txt"

# British spelling, both -ise and -ize, with the common variants. SCOWL files proper names,
# capitalised words, abbreviations and contractions separately; only "words" is read.
SPELLINGS = ("english", "british", "british_z", "british_variant_1")
# 80 is the largest size SCOWL describes as valid words; 95 adds many names and non-words.
MAX_SIZE = 80
# Two letters is the shortest the app can show, nine the English rack.
WORD = re.compile(r"[a-z]{2,9}")
# Racial slurs, as SCOWL lists them.
SLUR_FILES = ("misc/offensive.1", "misc/offensive.2")
# Plurals of letter names, unit symbols and abbreviations that SCOWL files as words.
NOT_WORDS = frozenset(
    "bs cs ds fs gs hs js ks ls ms ns ps qs rs ss ts ws xs zs "
    "kb lm ln lx mb mf csc csch dkl hhd".split()
)


def fetch(path: Path | None) -> bytes:
    if path is not None:
        data = path.read_bytes()
    else:
        with urllib.request.urlopen(URL, timeout=120) as response:
            data = response.read()
    digest = hashlib.sha256(data).hexdigest()
    if digest != SHA256:
        sys.exit(f"SCOWL archive has SHA-256 {digest}, expected {SHA256}")
    return data


def read(archive: tarfile.TarFile, name: str) -> str:
    try:
        member = archive.extractfile(f"scowl-{VERSION}/{name}")
    except KeyError:
        member = None
    if member is None:
        sys.exit(f"{name} is not a file in the SCOWL archive")
    return member.read().decode("latin-1")


def plain(word: str) -> str:
    """The word without accents: the game's English tiles have none."""
    decomposed = unicodedata.normalize("NFD", word.strip())
    return "".join(c for c in decomposed if not unicodedata.combining(c))


def build_words(archive: tarfile.TarFile) -> str:
    pattern = re.compile(
        rf"scowl-{re.escape(VERSION)}/final/(?:{'|'.join(SPELLINGS)})-words\.(\d+)"
    )
    words: set[str] = set()
    for name in archive.getnames():
        match = pattern.fullmatch(name)
        if match and int(match[1]) <= MAX_SIZE:
            lines = read(archive, name.split("/", 1)[1]).splitlines()
            words.update(w for w in map(plain, lines) if WORD.fullmatch(w))
    for name in SLUR_FILES:
        words -= {plain(line).lower() for line in read(archive, name).splitlines()}
    words -= NOT_WORDS
    return "".join(f"{word}\n" for word in sorted(words))


def build_notice(archive: tarfile.TarFile) -> str:
    """SCOWL's copyright file, then the whole UKACD document, which its licence requires."""
    parts = [read(archive, "Copyright"), read(archive, "r/ukacd/readme.txt")]
    text = f"\n\n{'=' * 78}\n\n".join(part.strip("\r\n") for part in parts)
    return "".join(f"{line.rstrip()}\n" for line in text.splitlines())


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--archive", type=Path, help="a downloaded SCOWL release")
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args()

    with tarfile.open(fileobj=io.BytesIO(fetch(args.archive)), mode="r:gz") as archive:
        outputs = {WORDS: build_words(archive), NOTICE: build_notice(archive)}

    differs = False
    for path, text in outputs.items():
        name = path.relative_to(ROOT).as_posix()
        if args.check:
            # read_text() translates a CRLF checkout back to LF.
            if not path.is_file() or path.read_text(encoding="utf-8") != text:
                print(f"{name} differs", file=sys.stderr)
                differs = True
        else:
            path.write_text(text, encoding="utf-8", newline="\n")
            print(f"wrote {name} ({len(text.splitlines())} lines)")
    return 1 if differs else 0


if __name__ == "__main__":
    sys.exit(main())
