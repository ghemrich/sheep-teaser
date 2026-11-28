#!/usr/bin/env python3
"""Check that the web reader and the PDF carry the same prose.

Both are generated from monograph/*.tex, but the web side goes through a converter that could silently drop text.
For every prose block of web/data.js (paragraphs, list items, headings, table cells, figure captions, notes) the
text before the first formula and the text after the last formula must appear in the PDF text. Comparison is on
letters only (case, punctuation, hyphenation, quotes and math are ignored), so typesetting does not matter.

Usage: check_pdf_web_sync.py [monograph/main.pdf]     (needs pdftotext from poppler)
"""

from __future__ import annotations

import html
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MIN_LETTERS = 18
KEY = 45  # letters compared at each end of a piece, so a page break in the middle cannot cause a false alarm


def letters(text: str) -> str:
    text = text.replace("\ufb01", "fi").replace("\ufb02", "fl").replace("\ufb00", "ff")
    return re.sub(r"[^a-z]", "", text.lower())


def strip_page_furniture(text: str) -> str:
    """Remove running headers (all capitals) and page numbers, which interrupt text at page breaks."""
    keep = []
    for line in text.replace("\f", "\n").splitlines():
        stripped = line.strip()
        if re.fullmatch(r"\d+", stripped):
            continue
        core = re.sub(r"[^A-Za-z]", "", stripped)
        if len(core) > 8 and stripped == stripped.upper() and re.search(r"[A-Z]", stripped):
            continue
        keep.append(line)
    return "\n".join(keep)


def plain_parts(markup: str) -> list[str]:
    """Split markup into the runs of text between formulas."""
    markup = re.sub(r"<br\s*/?>", " ", markup)
    markup = re.sub(r"<[^>]+>", "", markup)
    markup = html.unescape(markup)
    parts = re.split(r"\$[^$]*\$", markup)
    return [p for p in parts]


def load_blocks() -> list[tuple[str, str]]:
    raw = (ROOT / "web" / "data.js").read_text()
    data = json.loads(raw[raw.index("= ") + 2 :].rstrip(";\n"))
    out: list[tuple[str, str]] = []
    for ch in data["content"]["chapters"]:
        where = f"chapter {ch['number']}" if ch["number"] else "reader's note"
        out.append((where, ch["title"]))
        for b in ch["blocks"]:
            t = b["t"]
            if t in ("p", "h2", "h3", "h4", "sketch", "hint"):
                out.append((where, b["html"]))
            elif t == "list":
                out += [(where, x) for x in b["items"]]
            elif t == "table":
                out += [(where, c) for row in [b["head"], *b["rows"]] for c in row]
            elif t == "figure":
                out.append((where, b["caption"]))
    return out


def main() -> int:
    pdf = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "monograph" / "main.pdf"
    stream = letters(strip_page_furniture(subprocess.run(["pdftotext", str(pdf), "-"], capture_output=True, text=True, check=True).stdout))
    missing = []
    checked = 0
    for where, markup in load_blocks():
        parts = plain_parts(markup)
        for chunk in {parts[0], parts[-1]} if parts else set():
            key = letters(chunk)
            if len(key) < MIN_LETTERS:
                continue
            for piece in {key[:KEY], key[-KEY:]}:
                checked += 1
                if piece not in stream:
                    missing.append(f"{where}: {chunk.strip()[:70]!r}")
                    break
    if missing:
        print("\n".join(missing[:40]))
        print(f"\nFAILED: {len(missing)} of {checked} text pieces on the web are not in the PDF")
        return 1
    print(f"OK: {checked} text pieces from the web reader all appear in the PDF")
    return 0


if __name__ == "__main__":
    sys.exit(main())
