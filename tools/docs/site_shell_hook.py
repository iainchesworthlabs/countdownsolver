# SPDX-FileCopyrightText: 2026 Iain Chesworth
# SPDX-License-Identifier: GPL-3.0-or-later
"""MkDocs hook: the company header and footer on every page of the site.

tools/docs/site-kit/v1/ is an exact copy of the company kit (https://iainchesworthlabs.com/assets/v1/). To move to a
newer kit, replace the whole folder. This hook

- fails the build when a file of the copy does not match the kit's own SHA256SUMS.txt;
- lets the templates include the kit's files as `icl-kit/header.html` and `icl-kit/footer.html`;
- puts `data-app="countdownsolver"` on <html>, which selects the palette of docs/theme.css;
- writes assets/icl-shell.css: the parts of the kit's icl.css that the header and the footer use. The whole file also
  styles bare elements such as body and h1, which breaks the pages of MkDocs Material.
"""

from __future__ import annotations

import hashlib
import re
from pathlib import Path

import jinja2

KIT = Path(__file__).resolve().parent / "site-kit" / "v1"
APP = "countdownsolver"

# (first text of the part, first text after it). Each has to occur one time in icl.css.
CSS_PARTS = (
    ("/* ---------- 1. Tokens", "/* ---------- 2. Base"),
    ("\n.icl-wrap {", "\n.icl-prose {"),
    ("/* ---------- 3. Header and app bar", "/* ---------- 4. Buttons"),
    ("/* ---------- 12. Footer", "/* ---------- 13. Motion"),
    ("/* ---------- Header: sticky", "/* ---------- Brand hero"),
)

# MkDocs Material sets the root font to 20px and the kit expects 16px, so a kit rem is 0.8 of a Material rem.
REM_SCALE = 0.8


def check_kit(kit: Path) -> None:
    """Raise ValueError when the copy is not the kit that its SHA256SUMS.txt describes."""
    for line in (kit / "kit" / "SHA256SUMS.txt").read_text(encoding="utf-8").splitlines():
        expected, name = line.split()
        # A checkout on Windows can have CRLF line endings.
        content = (kit / name).read_bytes().replace(b"\r\n", b"\n")
        if hashlib.sha256(content).hexdigest() != expected:
            raise ValueError(f"site_shell_hook: {name} is not the kit's file. Copy the kit again and do not edit it")


def scale_rem(css: str) -> str:
    """Scale each rem length, but not the ones in a media query: those do not use the root font of the page."""

    def scale(match: re.Match[str]) -> str:
        return f"{float(match.group(1)) * REM_SCALE:.5g}rem"

    lines = []
    for line in css.splitlines():
        query = re.match(r"\s*@media[^{]*\{", line)
        start = query.end() if query else 0
        lines.append(line[:start] + re.sub(r"(?<![\w.])(\d*\.?\d+)rem\b", scale, line[start:]))
    return "\n".join(lines) + "\n"


def shell_css(css: str) -> str:
    parts = []
    for first, after in CSS_PARTS:
        if css.count(first) != 1 or css.count(after) != 1:
            raise ValueError(f"site_shell_hook: icl.css changed near {first!r}. Correct CSS_PARTS")
        parts.append(css[css.index(first) : css.index(after)])
    return scale_rem("".join(parts))


def add_app(html: str) -> str:
    if html.count("<html ") != 1:
        raise ValueError("site_shell_hook: the page has no single <html> tag to carry data-app")
    return html.replace("<html ", f'<html data-app="{APP}" ', 1)


def on_config(config):  # noqa: ANN001, ANN201 (MkDocs passes its own types)
    check_kit(KIT)
    return config


def on_env(env, config, files):  # noqa: ANN001, ANN201
    kit_loader = jinja2.PrefixLoader({"icl-kit": jinja2.FileSystemLoader(str(KIT / "kit" / "partials"))})
    env.loader = jinja2.ChoiceLoader([env.loader, kit_loader])
    return env


def on_post_page(output, page, config):  # noqa: ANN001, ANN201
    return add_app(output)


def on_post_template(output_content, template_name, config):  # noqa: ANN001, ANN201
    return add_app(output_content) if template_name == "404.html" else output_content


def on_post_build(config):  # noqa: ANN001, ANN201
    target = Path(config["site_dir"]) / "assets" / "icl-shell.css"
    target.write_text(shell_css((KIT / "icl.css").read_text(encoding="utf-8")), encoding="utf-8")
