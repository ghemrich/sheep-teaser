#!/usr/bin/env python3
"""Compile every monograph/figures/*.tex (a seeded tikzpicture) to web/figures/<name>.svg.

The PDF includes the same files inline via \\sketchfig; the web reader shows the SVGs.
Needs pdflatex (with the `standalone` class) and pdftocairo (poppler).
Usage: build_figures.py [name ...]   (default: all figures)
"""

from __future__ import annotations

import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
FIG = ROOT / "monograph" / "figures"
OUT = ROOT / "web" / "figures"

WRAPPER = r"""\documentclass[border=5pt]{standalone}
\usepackage[T1]{fontenc}
\usepackage{lmodern}
\usepackage{sketchmath}
\begin{document}
\input{%s}
\end{document}
"""


def build(src: Path) -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp:
        tmpdir = Path(tmp)
        (tmpdir / "fig.tex").write_text(WRAPPER % src.as_posix())
        env_tex = f"{ROOT / 'monograph'}:"
        run = subprocess.run(
            ["pdflatex", "-interaction=nonstopmode", "-halt-on-error", "fig.tex"],
            cwd=tmpdir, capture_output=True, text=True,
            env={**__import__("os").environ, "TEXINPUTS": env_tex},
        )
        if run.returncode != 0:
            sys.exit(f"{src.name}: pdflatex failed\n" + "\n".join(l for l in run.stdout.splitlines() if l.startswith("!") or "Error" in l))
        target = OUT / f"{src.stem}.svg"
        subprocess.run(["pdftocairo", "-svg", "fig.pdf", str(target)], cwd=tmpdir, check=True)
    enlarge(target)
    return target


WEB_SCALE = 1.8  # intrinsic size on the page; the viewBox keeps the drawing sharp at any size


def enlarge(svg: Path) -> None:
    """Scale the width/height attributes of the root element (the viewBox is untouched)."""
    text = svg.read_text()

    def scale(m: "re.Match[str]") -> str:
        return f'{m.group(1)}="{float(m.group(2)) * WEB_SCALE:.2f}{m.group(3) or ""}"'

    m = re.search(r"<svg\b[^>]*>", text)
    tag = re.sub(r'\b(width|height)="([\d.]+)(pt|px)?"', scale, m.group(0), count=2)
    svg.write_text(text[: m.start()] + tag + text[m.end():])


def main() -> None:
    names = sys.argv[1:]
    sources = sorted(FIG.glob("*.tex"))
    if names:
        sources = [s for s in sources if s.stem in names]
    failed = []
    for src in sources:
        try:
            print("built", build(src).relative_to(ROOT))
        except SystemExit as err:
            failed.append(str(err))
    if failed:
        sys.exit("\n".join(failed))
    # drop SVGs whose source is gone
    known = {s.stem for s in FIG.glob("*.tex")}
    for svg in OUT.glob("*.svg"):
        if svg.stem not in known:
            svg.unlink()
            print("removed stale", svg.name)


if __name__ == "__main__":
    if not shutil.which("pdftocairo"):
        sys.exit("pdftocairo (poppler) is required")
    main()
