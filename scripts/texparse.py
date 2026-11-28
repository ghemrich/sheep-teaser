"""Parser for the formal items (definition, axiom, lemma, theorem, corollary) of the monograph."""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

ITEM_TYPES = ("definition", "axiom", "lemma", "theorem", "corollary")
MONO_DIR = Path(__file__).resolve().parent.parent / "monograph"

BEGIN_RE = re.compile(
    r"\\begin\{(%s)\}(?:\[(.*)\])?\\label\{([^}]+)\}" % "|".join(ITEM_TYPES)
)


@dataclass
class Item:
    id: str
    type: str
    chapter: int
    title: str
    body_raw: str
    proof: str = ""
    symbols: list[str] = field(default_factory=list)
    plain: str = ""
    uses: list[str] = field(default_factory=list)
    source: str = ""
    line: int = 0

    @property
    def body(self) -> str:
        """Formal body without machine annotations."""
        out = self.body_raw
        for macro in ("syms", "plain", "uses"):
            out = strip_macro(out, macro)
        return out.strip()

    @property
    def dependencies(self) -> list[str]:
        deps = list(self.uses) + re.findall(r"\\ref\{([^}]+)\}", self.proof)
        seen: list[str] = []
        for d in deps:
            if d != self.id and d not in seen:
                seen.append(d)
        return seen


def read_group(s: str, i: int) -> tuple[str, int]:
    """Read a balanced {...} group starting at s[i] == '{'; return (content, index after)."""
    assert s[i] == "{", s[i : i + 20]
    depth = 0
    for j in range(i, len(s)):
        if s[j] == "{" and (j == 0 or s[j - 1] != "\\"):
            depth += 1
        elif s[j] == "}" and (j == 0 or s[j - 1] != "\\"):
            depth -= 1
            if depth == 0:
                return s[i + 1 : j], j + 1
    raise ValueError("unbalanced group")


def find_macro(s: str, name: str) -> tuple[str, int, int] | None:
    m = re.search(r"\\%s\{" % name, s)
    if not m:
        return None
    content, end = read_group(s, m.end() - 1)
    return content, m.start(), end


def strip_macro(s: str, name: str) -> str:
    while True:
        found = find_macro(s, name)
        if not found:
            return s
        _, a, b = found
        s = s[:a] + s[b:]


def split_top(s: str, sep: str) -> list[str]:
    parts, depth, cur = [], 0, ""
    for ch in s:
        if ch == "{":
            depth += 1
        elif ch == "}":
            depth -= 1
        if ch == sep and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    parts.append(cur)
    return [p.strip() for p in parts if p.strip()]


def strip_comments(s: str) -> str:
    return re.sub(r"(?<!\\)%.*", "", s)


def chapter_files(main_tex: Path | None = None) -> list[Path]:
    main = main_tex or MONO_DIR / "main.tex"
    names = re.findall(r"\\input\{(ch[^}]+)\}", main.read_text())
    return [MONO_DIR / f"{n}.tex" for n in names]


def parse_items() -> list[Item]:
    items: list[Item] = []
    chapter = 0
    for path in chapter_files():
        text = strip_comments(path.read_text())
        pos = 0
        for m in re.finditer(
            r"\\chapter(\*?)(?:\[[^\]]*\])?\{|%s" % BEGIN_RE.pattern, text
        ):
            if m.group(0).startswith("\\chapter"):
                if m.group(1) != "*":
                    chapter += 1
                continue
            typ, title, label = m.group(2), m.group(3) or "", m.group(4)
            end_tag = "\\end{%s}" % typ
            end = text.index(end_tag, m.end())
            body = text[m.end() : end]
            rest = text[end + len(end_tag) :]
            proof = ""
            fm = re.match(r"\s*\\begin\{fitchproof\}(.*?)\\end\{fitchproof\}", rest, re.S)
            if fm:
                proof = fm.group(1).strip()
            item = Item(
                id=label,
                type=typ,
                chapter=chapter,
                title=title,
                body_raw=body,
                proof=proof,
                source=path.name,
                line=text.count("\n", 0, m.start()) + 1,
            )
            syms = find_macro(body, "syms")
            if syms:
                item.symbols = split_top(syms[0], "|")
            plain = find_macro(body, "plain")
            if plain:
                item.plain = plain[0].strip()
            uses = find_macro(body, "uses")
            if uses:
                item.uses = [u.strip() for u in uses[0].split(",") if u.strip()]
            items.append(item)
            pos = end
    return items


def read_numbers(aux: Path | None = None) -> dict[str, str]:
    aux = aux or MONO_DIR / "main.aux"
    if not aux.exists():
        return {}
    return dict(re.findall(r"\\newlabel\{([^}]+)\}\{\{([^}]*)\}", aux.read_text()))
