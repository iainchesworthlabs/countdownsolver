# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""What the non-English word list builders share.

Each of tools/build_word_list_<code>.py (fr, de, es, ar, he, yi) turns one pinned, checksum-verified
release of an openly licensed source into apps/countdownsolver/resources/dictionary/words_<code>.txt
and a words_<code>.json beside it. The JSON holds the entry for the third-party licences screen,
including the licence text. The English list has its own tool, build_word_list.py.

A builder supplies the source (URL, SHA-256), a build function from the downloaded bytes to the
files it writes, and calls main(). Both of these run it:

    python3 tools/build_word_list_fr.py [--archive FILE] [--check]

Without --archive the release is downloaded. Either way its SHA-256 has to match. Archives are read,
never unpacked or run. --check writes nothing and fails if a committed file differs.

A list built from several separate files (the Hebrew one) calls main_many() instead, with --archive-dir.

The filter each builder applies is described in apps/countdownsolver/resources/dictionary/README.md.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import sys
import unicodedata
import urllib.request
from collections.abc import Callable, Iterable, Mapping
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DICTIONARY_DIR = ROOT / "apps/countdownsolver/resources/dictionary"


def words_path(code: str) -> Path:
    return DICTIONARY_DIR / f"words_{code}.txt"


def licence_path(code: str) -> Path:
    return DICTIONARY_DIR / f"words_{code}.json"


def fetch(url: str, sha256: str, archive: Path | None) -> bytes:
    """The release's bytes, from a file or the network; exits if they are not the pinned ones."""
    if archive is not None:
        data = archive.read_bytes()
    else:
        request = urllib.request.Request(url, headers={"User-Agent": "countdownsolver-word-lists"})
        with urllib.request.urlopen(request, timeout=300) as response:
            data = response.read()
    digest = hashlib.sha256(data).hexdigest()
    if digest != sha256:
        sys.exit(f"{url} has SHA-256 {digest}, expected {sha256}")
    return data


def normalise(word: str) -> str:
    """Lower case, in the composed form the loader expects (it drops combining marks)."""
    return unicodedata.normalize("NFC", word.strip()).lower()


def words_text(words: Iterable[str]) -> str:
    """One word per line, sorted, without repeats."""
    return "".join(f"{word}\n" for word in sorted(set(words)))


def licence_json(
    *,
    name: str,
    version: str,
    summary: str,
    copyright: str,
    licence_name: str,
    licence_url: str,
    notice: str,
) -> str:
    """The licences screen entry, in the keys LicensesDialog.qml reads."""
    entry = {
        "name": name,
        "version": version,
        "summary": summary,
        "copyright": copyright,
        "licenseName": licence_name,
        "licenseUrl": licence_url,
        "notice": "".join(f"{line.rstrip()}\n" for line in notice.strip("\r\n").splitlines()),
    }
    return json.dumps(entry, ensure_ascii=False, indent=2) + "\n"


def write_or_check(outputs: Mapping[Path, str], check: bool) -> int:
    differs = False
    for path, text in outputs.items():
        name = path.relative_to(ROOT).as_posix()
        if check:
            # read_text() translates a CRLF checkout back to LF.
            if not path.is_file() or path.read_text(encoding="utf-8") != text:
                print(f"{name} differs", file=sys.stderr)
                differs = True
        else:
            path.write_text(text, encoding="utf-8", newline="\n")
            print(f"wrote {name} ({len(text.splitlines())} lines)")
    return 1 if differs else 0


def main(
    description: str,
    url: str,
    sha256: str,
    build: Callable[[bytes], Mapping[Path, str]],
    argv: list[str] | None = None,
) -> int:
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument("--archive", type=Path, help="a downloaded copy of the pinned release")
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args(argv)
    return write_or_check(build(fetch(url, sha256, args.archive)), args.check)


def main_many(
    description: str,
    sources: Mapping[str, tuple[str, str]],
    build: Callable[[Mapping[str, bytes]], Mapping[Path, str]],
    argv: list[str] | None = None,
) -> int:
    """main() for a list built from several pinned files, not one release.

    sources maps a name to (URL, SHA-256). build gets each file's bytes by that name. With
    --archive-dir DIR, the files are read from DIR under those names instead of downloaded; each
    still has to match its SHA-256.
    """
    parser = argparse.ArgumentParser(description=description)
    parser.add_argument(
        "--archive-dir", type=Path, help="a folder with downloaded copies, named as the sources"
    )
    parser.add_argument("--check", action="store_true", help="compare, write nothing")
    args = parser.parse_args(argv)
    files = {
        name: fetch(url, sha256, None if args.archive_dir is None else args.archive_dir / name)
        for name, (url, sha256) in sources.items()
    }
    return write_or_check(build(files), args.check)
