# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Checks on the bundled word lists that need no network.

Run by CI with the other tests here. To also rebuild every list from its pinned release and compare
(it downloads each one), set COUNTDOWN_CHECK_WORD_LISTS=1.
"""

import hashlib
import json
import os
import subprocess
import sys
import tempfile
import unicodedata
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(ROOT / "tools"))

import build_word_list_es as es  # noqa: E402
import hunspell_lib  # noqa: E402
import word_list_lib as lib  # noqa: E402

CODES = ("en", "fr", "de", "es", "ar", "he", "yi")
LICENCE_KEYS = {"name", "version", "summary", "copyright", "licenseName", "licenseUrl", "notice"}


class WordListFiles(unittest.TestCase):
    def test_every_list_is_sorted_unique_normalised_lines(self):
        for code in CODES:
            with self.subTest(code=code):
                # A Windows checkout may turn LF into CRLF.
                data = lib.words_path(code).read_bytes().replace(b"\r\n", b"\n")
                self.assertNotIn(b"\r", data)
                self.assertTrue(data.endswith(b"\n"))
                words = data.decode("utf-8").split("\n")[:-1]
                self.assertTrue(words)
                # A built list is sorted and has no repeats; the old hand-written ones do not.
                if code == "en" or lib.licence_path(code).exists():
                    self.assertEqual(words, sorted(set(words)))
                for word in words:
                    self.assertEqual(word, word.strip())
                    self.assertTrue(word)
                    self.assertEqual(word, unicodedata.normalize("NFC", word).lower())

    def test_a_list_with_a_licence_file_has_a_builder_and_a_whole_entry(self):
        for code in CODES[1:]:
            path = lib.licence_path(code)
            if not path.exists():
                continue
            with self.subTest(code=code):
                self.assertTrue((ROOT / f"tools/build_word_list_{code}.py").is_file())
                entry = json.loads(path.read_text(encoding="utf-8"))
                self.assertEqual(set(entry), LICENCE_KEYS)
                for key in LICENCE_KEYS:
                    self.assertTrue(entry[key].strip(), key)

    def test_every_builder_has_a_licence_file(self):
        for tool in (ROOT / "tools").glob("build_word_list_*.py"):
            code = tool.stem.rsplit("_", 1)[1]
            with self.subTest(code=code):
                self.assertIn(code, CODES)
                self.assertTrue(lib.licence_path(code).is_file())


class Library(unittest.TestCase):
    def test_words_text_sorts_and_removes_repeats(self):
        self.assertEqual(lib.words_text(["b", "a", "b"]), "a\nb\n")

    def test_normalise_composes_and_lowers(self):
        self.assertEqual(lib.normalise(" Café "), "café")

    def test_licence_json_trims_trailing_space(self):
        entry = json.loads(
            lib.licence_json(
                name="n", version="1", summary="s", copyright="c", licence_name="l",
                licence_url="u", notice="a  \nb\n\n",
            )
        )
        self.assertEqual(entry["notice"], "a\nb\n")


class MainMany(unittest.TestCase):
    """main_many() reads several pinned files, by name, from a folder; no network."""

    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.root = Path(self.dir.name)
        (self.root / "a.txt").write_bytes(b"one")
        (self.root / "b.txt").write_bytes(b"two")
        self.sources = {
            "a.txt": ("https://example.invalid/a", hashlib.sha256(b"one").hexdigest()),
            "b.txt": ("https://example.invalid/b", hashlib.sha256(b"two").hexdigest()),
        }
        self.out = lib.words_path("xx")

    def run_main(self, sources, *flags):
        seen = {}

        def build(files):
            seen.update(files)
            return {self.out: "text"}

        with mock.patch.object(lib, "write_or_check", return_value=0) as write:
            code = lib.main_many("d", sources, build, ["--archive-dir", str(self.root), *flags])
        return code, seen, write

    def test_build_gets_each_file_by_name_and_the_check_flag_is_passed_on(self):
        code, seen, write = self.run_main(self.sources, "--check")
        self.assertEqual(code, 0)
        self.assertEqual(seen, {"a.txt": b"one", "b.txt": b"two"})
        write.assert_called_once_with({self.out: "text"}, True)

    def test_a_file_that_is_not_the_pinned_one_stops_the_build(self):
        sources = dict(self.sources, **{"b.txt": ("https://example.invalid/b", "0" * 64)})
        with self.assertRaises(SystemExit):
            self.run_main(sources)

    def test_a_missing_file_is_an_error(self):
        sources = dict(self.sources, **{"c.txt": ("https://example.invalid/c", "0" * 64)})
        with self.assertRaises(FileNotFoundError):
            self.run_main(sources)


def lines(*parts):
    return chr(10).join(parts)


class Hunspell(unittest.TestCase):
    AFF = lines("SET UTF-8", "NEEDAFFIX n", "SFX A Y 2", "SFX A 0 s .", "SFX A y ies [^aeiou]y",
                "PFX B Y 1", "PFX B 0 un .")

    def test_suffixes_prefixes_and_their_cross_product(self):
        forms = hunspell_lib.expand(lines("3", "cat/AB", "city/A", "root/n"), self.AFF)
        self.assertEqual(forms, {"cat", "cats", "uncat", "uncats", "city", "cities", "citys"})

    def test_long_flags(self):
        aff = lines("FLAG long", "SFX Aa N 1", "SFX Aa 0 ed .")
        self.assertEqual(hunspell_lib.expand(lines("1", "walk/Aa"), aff), {"walk", "walked"})

    def test_forbidden_words_are_left_out(self):
        self.assertEqual(hunspell_lib.expand(lines("1", "bad/!"), "FORBIDDENWORD !"), set())


class Spanish(unittest.TestCase):
    AFF = lines("SET UTF-8", "FLAG UTF-8", "SFX A Y 2", "SFX A ar o ar$", "SFX A ar amos ar$",
                "SFX À Y 2", "SFX À 0 lo ar$", "SFX À 0 selos ar$",
                "SFX N Y 1", "SFX N a illa a$")

    def test_flags_whose_rules_all_add_a_pronoun_are_found(self):
        self.assertEqual(es.pronoun_flags(self.AFF), frozenset({"À"}))

    def test_stems_lose_those_flags_and_the_forms_with_a_pronoun_go(self):
        dic = lines("2", "hablar/AÀ", "casa/N")
        self.assertEqual(
            hunspell_lib.expand(dic, self.AFF),
            {"hablar", "hablo", "hablamos", "hablarlo", "hablarselos", "casa", "casilla"},
        )
        self.assertEqual(
            hunspell_lib.expand(es.without_flags(dic, es.pronoun_flags(self.AFF)), self.AFF),
            {"hablar", "hablo", "hablamos", "casa", "casilla"},
        )

    def test_the_tiles_keep_n_tilde_and_fold_accents(self):
        self.assertEqual(es.tiles("pingüino"), "pinguino")
        self.assertEqual(es.tiles("niño"), "niño")
        self.assertIsNone(es.tiles("ça"))
        self.assertIsNone(es.tiles("a-b"))

    def test_keep_applies_the_filter(self):
        for word in ("hablo", "niño", "canción", "mi", "vi", "xi", "ya", "ño"):
            with self.subTest(word=word):
                self.assertTrue(es.keep(word))
        for word in ("Madrid", "a", "kg", "cl", "dix", "etc", "pág", "maricón", "negratas",
                     "desesperanzado", "cœur", "a-b"):
            with self.subTest(word=word):
                self.assertFalse(es.keep(word))

    def test_the_built_list_has_conjugations_and_no_pronoun_forms(self):
        words = set(lib.words_path("es").read_text(encoding="utf-8").split())
        for word in ("hablo", "hablaban", "hablarán", "comías", "comiendo", "vivieron", "viviré",
                     "casas", "niñas", "gatas", "rápidos", "pingüinos", "lápices", "incierto"):
            with self.subTest(word=word):
                self.assertIn(word, words)
        for word in ("hacerlo", "amarte", "comiéndose", "kg", "pts", "madrid"):
            with self.subTest(word=word):
                self.assertNotIn(word, words)

    def test_the_built_list_fits_the_tiles(self):
        for word in lib.words_path("es").read_text(encoding="utf-8").split():
            tiles = es.tiles(word)
            self.assertIsNotNone(tiles, word)
            self.assertTrue(es.MIN_TILES <= len(tiles) <= es.MAX_TILES, word)


@unittest.skipUnless(os.environ.get("COUNTDOWN_CHECK_WORD_LISTS"), "downloads every release")
class Rebuild(unittest.TestCase):
    def test_every_builder_check_passes(self):
        for tool in sorted((ROOT / "tools").glob("build_word_list*.py")):
            with self.subTest(tool=tool.name):
                result = subprocess.run(
                    [sys.executable, "-I", str(tool), "--check"], capture_output=True, text=True
                )
                self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
