#!/usr/bin/env python3
"""Cross-chapter audit of the monograph sources (STEP_07).

Checks:
  1. every \\ref / \\uses target exists, and labels are unique;
  2. definition-before-use: every dependency of an item appears earlier in the book;
  3. no natural language inside formal boxes (statements and Fitch proofs);
  4. every chapter 2..12 has the five parts \\beat{1}..\\beat{5} in order; a chapter that needs several tools may run
     the first four parts in several rounds (1 2 3 4, 1 2 3 4, ...) before the final 5 (numbers are hidden markers);
  5. every \\sketchfig names an existing TikZ file, has alt text and a built web SVG, and no figure is unused;
  6. lightness: no prose paragraph is longer than MAX_WORDS words;
  7. no meta-talk: the text must not describe itself or print the writer's scaffolding (META_PHRASES).

Exit status is non-zero if any check fails.
"""

from __future__ import annotations

import re
import sys

from texparse import MONO_DIR, chapter_files, parse_items, read_group, strip_comments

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
    seen: dict[int, list[int]] = {}
    for path in chapter_files():
        text = strip_comments(path.read_text())
        for m in re.finditer(r"\\chapter(\*?)|\\beat\{([1-9])\}", text):
            if m.group(0).startswith("\\chapter"):
                if not m.group(1):
                    chapter += 1
            else:
                seen.setdefault(chapter, []).append(int(m.group(2)))
    for ch in range(2, 13):
        marks = seen.get(ch, [])
        rounds, last = marks[:-1], marks[-1:]
        ok = last == [5] and rounds and len(rounds) % 4 == 0 and all(
            rounds[i : i + 4] == [1, 2, 3, 4] for i in range(0, len(rounds), 4)
        )
        if not ok:
            errors.append(f"chapter {ch}: expected parts (1 2 3 4) repeated, then 5; found {marks}")


MAX_WORDS = 95

# Phrases that describe the text or the writing scaffolding instead of showing it (see docs/STYLE.md).
META_PHRASES = [
    "beat 1", "beat 2", "beat 3", "beat 4", "beat 5", "napkin sketch", "human hook", "friendly translation",
    "formal summit", "toy sandbox", "detective", "gym", "i promise", "welcome!", "traditional", "wobbly",
    "this book is warm", "friendly", "warm and", "let us put on", "mental movie", "genetic method",
]


def check_meta(errors: list[str]) -> None:
    for path in chapter_files():
        text = strip_comments(path.read_text())
        text = re.sub(r"\\begin\{formalbox\}.*?\\end\{formalbox\}", " ", text, flags=re.S)
        low = text.lower()
        for phrase in META_PHRASES:
            if phrase in low:
                errors.append(f"{path.name}: meta-talk, the text mentions {phrase!r}")


def prose_paragraphs(text: str) -> list[str]:
    text = strip_comments(text)
    text = re.sub(r"\\begin\{formalbox\}.*?\\end\{formalbox\}", "\n\n", text, flags=re.S)
    text = re.sub(r"\\begin\{(tabularx|tikzpicture)\}.*?\\end\{\1\}", "\n\n", text, flags=re.S)
    text = re.sub(r"\\\[.*?\\\]", " ", text, flags=re.S)
    text = re.sub(r"\\item\b|\\begin\{(enumerate|itemize)\}|\\end\{(enumerate|itemize)\}", "\n\n", text)
    return [p for p in re.split(r"\n\s*\n", text) if p.strip()]


def check_lightness(errors: list[str]) -> None:
    for path in chapter_files():
        for para in prose_paragraphs(path.read_text()):
            if para.lstrip().startswith(("\\sketchfig", "\\sketchalong", "\\proofhint")):
                continue
            plain = re.sub(r"\\[A-Za-z]+\*?|[{}$~\\]", " ", para)
            words = len(plain.split())
            if words > MAX_WORDS:
                errors.append(f"{path.name}: paragraph of {words} words (limit {MAX_WORDS}): {plain.split()[0:6]}")


def check_figures(errors: list[str]) -> None:
    root = MONO_DIR.parent
    used: set[str] = set()
    for path in chapter_files():
        raw = strip_comments(path.read_text())
        for m in re.finditer(r"\\sketchfig\{([^}]+)\}\{", raw):
            name = m.group(1)
            used.add(name)
            args = []
            pos = m.start() + len("\\sketchfig")
            for _ in range(3):
                content, pos = read_group(raw, pos)
                args.append(content)
            if not (MONO_DIR / "figures" / f"{name}.tex").exists():
                errors.append(f"{path.name}: figure {name} has no monograph/figures/{name}.tex")
            if not (root / "web" / "figures" / f"{name}.svg").exists():
                errors.append(f"{path.name}: figure {name} has no web/figures/{name}.svg (run scripts/build_figures.py)")
            if len(args[2].split()) < 8:
                errors.append(f"{path.name}: figure {name} needs descriptive alt text (>= 8 words)")
    for f in (MONO_DIR / "figures").glob("*.tex"):
        if f.stem not in used:
            errors.append(f"figure {f.name} is never used")


def main() -> int:
    errors: list[str] = []
    check_refs(errors)
    check_order(errors)
    check_formal_text(errors)
    check_beats(errors)
    check_lightness(errors)
    check_meta(errors)
    check_figures(errors)
    items = parse_items()
    if errors:
        print("\n".join(errors))
        print(f"\nFAILED: {len(errors)} problem(s) in {len(items)} items")
        return 1
    print(f"OK: {len(items)} formal items, no forward references, no prose in formal blocks")
    return 0


if __name__ == "__main__":
    sys.exit(main())
