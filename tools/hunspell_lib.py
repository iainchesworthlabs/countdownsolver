# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""Expand a Hunspell dictionary (.dic and .aff) into the words it accepts.

Hunspell stores stems with affix flags and writes the rest in rules. The word list builders need the
forms, so this reads the part of the format they use, in plain Python:

- the flag styles of FLAG (single characters, "long" pairs, "UTF-8" characters and "num" numbers);
- PFX and SFX rules, with their strip, add, condition, continuation flags and cross-product marker;
- NEEDAFFIX, ONLYINCOMPOUND and FORBIDDENWORD, which keep a form out of the result.

A suffix's continuation flags may add a further suffix or, with a prefix that crosses, a prefix. Compound
rules (COMPOUND*), REP, MAP, BREAK and the like do not make forms and are ignored. Nothing here runs
code from the dictionary.
"""

from __future__ import annotations

import re
from collections.abc import Iterator
from dataclasses import dataclass, field


@dataclass(frozen=True)
class Rule:
    strip: str
    add: str
    condition: re.Pattern[str]
    continuation: tuple[str, ...]
    cross: bool


@dataclass
class Affixes:
    flag_mode: str = "char"
    need_affix: str | None = None
    only_in_compound: str | None = None
    forbidden: str | None = None
    prefixes: dict[str, list[Rule]] = field(default_factory=dict)
    suffixes: dict[str, list[Rule]] = field(default_factory=dict)

    def flags(self, text: str) -> tuple[str, ...]:
        if self.flag_mode == "long":
            return tuple(text[i : i + 2] for i in range(0, len(text), 2))
        if self.flag_mode == "num":
            return tuple(part for part in text.split(",") if part)
        return tuple(text)


def parse_affixes(aff_text: str) -> Affixes:
    affixes = Affixes()
    lines = [line.split() for line in aff_text.splitlines()]
    for parts in lines:
        if len(parts) >= 2 and parts[0] == "FLAG":
            affixes.flag_mode = "long" if parts[1] == "long" else "num" if parts[1] == "num" else "char"
    for parts in lines:
        if len(parts) >= 2 and parts[0] == "NEEDAFFIX":
            affixes.need_affix = parts[1]
        elif len(parts) >= 2 and parts[0] == "ONLYINCOMPOUND":
            affixes.only_in_compound = parts[1]
        elif len(parts) >= 2 and parts[0] == "FORBIDDENWORD":
            affixes.forbidden = parts[1]
    cross: dict[tuple[str, str], bool] = {}
    for parts in lines:
        if len(parts) < 4 or parts[0] not in ("PFX", "SFX"):
            continue
        kind, flag = parts[0], parts[1]
        if len(parts) == 4 and parts[3].isdigit():
            cross[(kind, flag)] = parts[2] == "Y"  # the header line of a group
            continue
        strip = "" if parts[2] == "0" else parts[2]
        add, _, continuation = parts[3].partition("/")
        add = "" if add == "0" else add
        condition = parts[4] if len(parts) > 4 else "."
        pattern = re.compile(f"^{condition}" if kind == "PFX" else f"{condition}$")
        rule = Rule(strip, add, pattern, affixes.flags(continuation), cross.get((kind, flag), False))
        table = affixes.prefixes if kind == "PFX" else affixes.suffixes
        table.setdefault(flag, []).append(rule)
    return affixes


def _suffix_forms(
    word: str, flags: tuple[str, ...], affixes: Affixes, depth: int = 0
) -> Iterator[tuple[str, bool, tuple[str, ...]]]:
    """(form, may take a prefix, its continuation flags) for each suffix the flags allow."""
    for flag in flags:
        for rule in affixes.suffixes.get(flag, ()):
            if rule.strip and not word.endswith(rule.strip):
                continue
            if not rule.condition.search(word):
                continue
            form = (word[: len(word) - len(rule.strip)] if rule.strip else word) + rule.add
            yield form, rule.cross, rule.continuation
            if depth < 2 and rule.continuation:
                yield from _suffix_forms(form, rule.continuation, affixes, depth + 1)


def expand(dic_text: str, aff_text: str) -> set[str]:
    """Every form the dictionary accepts, as written (case kept)."""
    affixes = parse_affixes(aff_text)
    forms: set[str] = set()
    for line in dic_text.splitlines()[1:]:  # the first line is the number of stems
        stem, _, rest = line.strip().partition("/")
        if not stem:
            continue
        flags = affixes.flags(rest.split()[0] if rest.split() else "")
        if affixes.forbidden in flags or affixes.only_in_compound in flags:
            continue
        if affixes.need_affix not in flags:
            forms.add(stem)
        suffixed = []
        for form, crosses, continuation in _suffix_forms(stem, flags, affixes):
            suffixed.append((form, crosses))
            if affixes.need_affix not in continuation and affixes.only_in_compound not in continuation:
                forms.add(form)
        for flag in flags:
            for rule in affixes.prefixes.get(flag, ()):
                bases = [stem] if affixes.need_affix not in rule.continuation else []
                bases += [form for form, crosses in suffixed if crosses and rule.cross]
                if affixes.need_affix not in flags:
                    bases = bases or [stem]
                for base in bases:
                    if (not rule.strip or base.startswith(rule.strip)) and rule.condition.search(base):
                        forms.add(rule.add + base[len(rule.strip) :])
    return forms
