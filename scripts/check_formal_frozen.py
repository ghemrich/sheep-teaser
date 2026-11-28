#!/usr/bin/env python3
"""Check that the formal layer of the monograph is unchanged relative to a git ref.

A "formal block" is every \\begin{formalbox} ... \\end{formalbox} environment (statements, annotations and
Fitch proofs included). The prose around the blocks may change freely; the blocks may not.

Usage: check_formal_frozen.py [REF]    (default: v0.1.0)
Exit status is non-zero if any block was added, removed, reordered or modified.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BLOCK = re.compile(r"\\begin\{formalbox\}.*?\\end\{formalbox\}", re.S)


def blocks(text: str) -> list[str]:
    return BLOCK.findall(text)


def old_blocks(ref: str) -> list[str]:
    names = subprocess.run(
        ["git", "ls-tree", "--name-only", ref, "monograph/"],
        cwd=ROOT, capture_output=True, text=True, check=True,
    ).stdout.split()
    out: list[str] = []
    for name in sorted(n for n in names if re.search(r"monograph/ch\d\d.*\.tex$", n)):
        out += blocks(subprocess.run(["git", "show", f"{ref}:{name}"], cwd=ROOT, capture_output=True, text=True, check=True).stdout)
    return out


def new_blocks() -> list[str]:
    out: list[str] = []
    for path in sorted((ROOT / "monograph").glob("ch[0-9][0-9]*.tex")):
        out += blocks(path.read_text())
    return out


def main() -> int:
    ref = sys.argv[1] if len(sys.argv) > 1 else "v0.1.0"
    old, new = old_blocks(ref), new_blocks()
    problems = []
    if len(old) != len(new):
        problems.append(f"block count changed: {len(old)} -> {len(new)}")
    for n, (a, b) in enumerate(zip(old, new), 1):
        if a != b:
            label = re.search(r"\\label\{([^}]+)\}", a)
            problems.append(f"block {n} ({label.group(1) if label else '?'}) differs")
    if problems:
        print("\n".join(problems))
        return 1
    print(f"OK: all {len(new)} formal blocks are byte-identical to {ref}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
