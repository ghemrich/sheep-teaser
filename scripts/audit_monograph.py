#!/usr/bin/env python3
"""Cross-chapter audit of the monograph sources (STEP_07).

Checks:
  1. every \\ref / \\uses target exists, and labels are unique;
  2. definition-before-use: every dependency of an item appears earlier in the book;
  3. no natural language inside formal boxes (statements and Fitch proofs);
  4. every chapter 2..12 follows the four beats.

Exit status is non-zero if any check fails.
"""

from __future__ import annotations

import re
import sys

from texparse import MONO_DIR, chapter_files, find_macro, parse_items, strip_comments, strip_macro

MATH_ENVS = ("align*", "gather*", "multline*", "equation*", "align", "gather")
RULE_WORDS = {
    "Prem", "Hyp", "Def", "MP", "MT", "CP", "UI", "UG", "EI", "EE", "RAA", "Cases",
    "IND", "Subst", "Arithmetic", "Pigeonhole", "D", "L", "T", "Ax", "Cor", "I", "E", "IH",
}
FORBIDDEN_TEXT = re.compile(r"\\(text|textit|textbf|textrm|mbox|emph)\b")


def check_refs(errors: list[str]) -> None:
    labels: dict[str, str] = {}
    for path in chapter_files():
        raw = strip_comments(path.read_text())
        for lab in re.findall(r"\\label\{([^}]+)\}", raw):
            if lab in labels:
                errors.append(f"duplicate label {lab} ({path.name}, {labels[lab]})")
            labels[lab] = path.name
    for path in chapter_files():
        raw = strip_comments(path.read_text())
        refs = re.findall(r"\\ref\{([^}]+)\}", raw)
        for uses in re.findall(r"\\uses\{([^}]*)\}", raw):
            refs += [u.strip() for u in uses.split(",") if u.strip()]
        for r in refs:
            if r not in labels:
                errors.append(f"{path.name}: undefined reference {r}")


def check_order(errors: list[str]) -> None:
    items = parse_items()
    index = {it.id: n for n, it in enumerate(items)}
    for it in items:
        for dep in it.dependencies:
            if dep not in index:
                errors.append(f"{it.id}: dependency {dep} is not a formal item")
            elif index[dep] >= index[it.id]:
                errors.append(f"{it.id} ({it.source}:{it.line}): forward reference to {dep}")


def strip_math(body: str) -> str:
    for env in MATH_ENVS:
        body = re.sub(
            r"\\begin\{%s\}.*?\\end\{%s\}" % (re.escape(env), re.escape(env)), "", body, flags=re.S
        )
    body = re.sub(r"\\\[.*?\\\]", "", body, flags=re.S)
    return body


def check_formal_text(errors: list[str]) -> None:
    for it in parse_items():
        where = f"{it.id} ({it.source}:{it.line})"
        residue = strip_math(it.body)
        residue = re.sub(r"\\label\{[^}]*\}", "", residue)
        if residue.strip():
            errors.append(f"{where}: text outside math in formal block: {residue.strip()[:60]!r}")
        if FORBIDDEN_TEXT.search(it.body):
            errors.append(f"{where}: \\text-like macro in formal block")
        for m in re.finditer(r"\\mathrm\{([^}]*)\}", it.body):
            if " " in m.group(1).strip():
                errors.append(f"{where}: multi-word \\mathrm{{{m.group(1)}}}")
        for line in re.finditer(r"\\fline\{", it.proof):
            args, pos = [], line.end() - 1
            for _ in range(3):
                start = pos
                depth = 0
                for j in range(start, len(it.proof)):
                    if it.proof[j] == "{":
                        depth += 1
                    elif it.proof[j] == "}":
                        depth -= 1
                        if depth == 0:
                            args.append(it.proof[start + 1 : j])
                            pos = j + 1
                            break
            num, formula, just = args
            if FORBIDDEN_TEXT.search(formula):
                errors.append(f"{where}: \\text-like macro in proof line {num}")
            j = re.sub(r"\$[^$]*\$|\\ref\{[^}]*\}|\\[,;:!\\ ]|[0-9\-\u2013,;.\\()]|\\", " ", just)
            for word in re.findall(r"[A-Za-z]+", j):
                if word not in RULE_WORDS:
                    errors.append(f"{where}: justification of line {num} contains {word!r}")


def check_beats(errors: list[str]) -> None:
    chapter = 0
    counts: dict[int, int] = {}
    for path in chapter_files():
        text = strip_comments(path.read_text())
        for m in re.finditer(r"\\chapter(\*?)|\\beat\{Beat ([1-4])", text):
            if m.group(0).startswith("\\chapter"):
                if not m.group(1):
                    chapter += 1
            else:
                counts[chapter] = counts.get(chapter, 0) + 1
    for ch in range(2, 13):
        if counts.get(ch, 0) < 4:
            errors.append(f"chapter {ch}: expected 4 beats, found {counts.get(ch, 0)}")


def main() -> int:
    errors: list[str] = []
    check_refs(errors)
    check_order(errors)
    check_formal_text(errors)
    check_beats(errors)
    items = parse_items()
    if errors:
        print("\n".join(errors))
        print(f"\nFAILED: {len(errors)} problem(s) in {len(items)} items")
        return 1
    print(f"OK: {len(items)} formal items, no forward references, no prose in formal blocks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
