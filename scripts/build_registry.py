#!/usr/bin/env python3
"""Export data/registry.json from the LaTeX sources (Contract A of the pipeline).

Run `make -C monograph` first so that main.aux provides the printed item numbers.
"""

from __future__ import annotations

import json
import sys
from pathlib import Path

import re

from texparse import MONO_DIR, parse_items, read_group, read_numbers

ROOT = Path(__file__).resolve().parent.parent
TITLE = "Wolves, Sheep, and Symmetry: A Formal Reconstruction"


ANNOTATION_MACROS = {"syms", "plain", "uses", "beat"}


def katex_macros() -> dict[str, str]:
    """Single-line \\newcommand definitions of macros.tex, for rendering latex_body with KaTeX."""
    macros = {"\\card": "\\lvert #1\\rvert"}
    for line in (MONO_DIR / "macros.tex").read_text().splitlines():
        m = re.match(r"\\newcommand\{\\(\w+)\}(\[(\d)\])?\{", line)
        if not m or m.group(1) in ANNOTATION_MACROS:
            continue
        body, _ = read_group(line, m.end() - 1)
        macros["\\" + m.group(1)] = body
    return macros


def build() -> dict:
    numbers = read_numbers()
    items = parse_items()
    if not numbers:
        sys.exit("main.aux not found: run `make -C monograph` first")
    ids = {i.id for i in items}
    out = []
    for it in items:
        missing = [d for d in it.dependencies if d not in ids]
        if missing:
            sys.exit(f"{it.id}: unknown dependencies {missing}")
        out.append(
            {
                "id": it.id,
                "type": it.type,
                "chapter": it.chapter,
                "number": numbers.get(it.id, ""),
                "title": it.title,
                "symbols_introduced": it.symbols,
                "dependencies": it.dependencies,
                "latex_body": it.body,
                "latex_proof": it.proof,
                "plain_summary": it.plain,
            }
        )
    return {"monograph_title": TITLE, "katex_macros": katex_macros(), "items": out}


def main() -> None:
    registry = build()
    target = ROOT / "data" / "registry.json"
    target.write_text(json.dumps(registry, indent=2, ensure_ascii=False) + "\n")
    print(f"wrote {target.relative_to(ROOT)}: {len(registry['items'])} items")


if __name__ == "__main__":
    main()
