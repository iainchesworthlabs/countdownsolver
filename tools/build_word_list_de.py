#!/usr/bin/env python3
# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Build the German word list, and its licence entry, from enz/german-wordlist.

    python3 tools/build_word_list_de.py [--archive FILE] [--check]

Without --archive the release is downloaded from GitHub. Either way its SHA-256 has to match, and
its files are read from the archive without being unpacked or run. --check writes nothing and
fails if a committed file differs from what the archive produces.

The filter is described in apps/countdownsolver/resources/dictionary/README.md. Changing it, or the
release, changes the game's answers.
"""

from __future__ import annotations

import io
import re
import sys
import tarfile
from collections.abc import Mapping
from pathlib import Path

# The isolated mode (python3 -I) leaves out the script's own folder.
sys.path.insert(0, str(Path(__file__).resolve().parent))

import word_list_lib as lib  # noqa: E402

TAG = "tanglet-20260903"
COMMIT = "3fe90f1cd251df640fdd2573f5b2bab45a8aab84"
URL = f"https://github.com/enz/german-wordlist/archive/refs/tags/{TAG}.tar.gz"
SHA256 = "269df9adbc681d920f814703deba2ba480554e20f69f996ea9e46fa1a49bcf4d"
FOLDER = f"german-wordlist-{TAG}"

# The German tiles, as in libs/solver/src/letters/alphabet.cpp: a to z and the three umlauts, each
# its own tile. The sharp s has no tile and plays as two s. Anything else (accents on loan words,
# hyphen, apostrophe) cannot be played.
LETTERS = frozenset("abcdefghijklmnopqrstuvwxyzäöüß")

# The German rack is nine tiles; two is the shortest word the app can show.
MIN_TILES, MAX_TILES = 2, 9

# Abbreviations that the source lists as words.
NOT_WORDS = frozenset({"pkw"})

# Racial, ethnic and homophobic slurs, with their other forms. This is a short list written for
# this filter, because no German list of them under a compatible licence was found (LDNOOBW's is
# broad profanity, and most of it is ordinary words). Swear words stay. A native speaker should
# review it.
SLURS = re.compile(
    "|".join(
        (
            r"(?:nick)?neger(?:ant|brot|in|kuss|lein|n|s)?",
            r"nigger(?:n|s)?",
            r"kanak(?:e|en|in)",
            r"kanack(?:e|en)",
            r"zigeuners?",
            r"itaker(?:in|n|s)?",
            r"polack(?:e|en)?",
            r"tschusch",
            r"itzig(?:e|s)?",
        )
    )
)


def tiles(word: str) -> int:
    """How many tiles the word takes: the sharp s takes two."""
    return len(word) + word.count("ß")


def keep(word: str) -> bool:
    if not word or not set(word) <= LETTERS:
        return False
    if not MIN_TILES <= tiles(word) <= MAX_TILES or word in NOT_WORDS:
        return False
    return not SLURS.fullmatch(word)


def build(data: bytes) -> Mapping[Path, str]:
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as archive:

        def read(name: str) -> str:
            member = archive.extractfile(f"{FOLDER}/{name}")
            assert member is not None, name
            return member.read().decode("utf-8")

        source = read("words")
        copying = read("COPYING")
        readme = read("README.md")
    # The source capitalises nouns; the game plays lower case. A word that has other characters
    # (é, ç, ñ, a hyphen) is dropped, not stripped of them. normalise() composes and lower-cases.
    words = {lib.normalise(line) for line in source.splitlines()}
    words_text = lib.words_text(word for word in words if keep(word))

    notice = "\n\n".join(
        (
            "German word list: enz/german-wordlist, tag " + TAG + " (commit " + COMMIT + ")",
            "https://github.com/enz/german-wordlist",
            readme.strip(),
            "The repository's COPYING file, which is its only licence statement, reads:",
            copying.strip(),
            "The list in this app is derived from that list. It keeps lower-case words that the"
            " German tiles can spell (2 to 9 tiles, with the sharp s taking two), and removes"
            " abbreviations and slurs. The repository does not say where its words came from."
            f" The unmodified list is at {URL}.",
        )
    )
    entry = lib.licence_json(
        name="enz/german-wordlist, the German word list",
        version=TAG,
        summary=(
            "The German word list: enz/german-wordlist, a list for word games, in lower case and"
            " filtered for the game's tiles."
        ),
        copyright=(
            "None claimed. The maintainer of enz/german-wordlist dedicated the list to the public"
            " domain."
        ),
        licence_name="CC0 1.0 Universal",
        licence_url="https://creativecommons.org/publicdomain/zero/1.0/",
        notice=notice,
    )
    return {lib.words_path("de"): words_text, lib.licence_path("de"): entry}


def main() -> int:
    return lib.main(__doc__.splitlines()[0], URL, SHA256, build)


if __name__ == "__main__":
    sys.exit(main())
