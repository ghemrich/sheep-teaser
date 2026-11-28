#!/usr/bin/env python3
"""Build web/data.js: registry, Lean manifest, dependency graph and the converted chapter text
as one `window.MONOGRAPH_DATA` object (so web/index.html works from file:// without CORS).

The converter handles exactly the LaTeX subset used by monograph/ch*.tex.
"""

from __future__ import annotations

import html
import json
import re
import sys
from pathlib import Path

from build_lean_manifest import scan_sources
from texparse import chapter_files, read_group, strip_comments

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

TYPE_WORD = {
    "Definition": "definition",
    "Axiom": "axiom",
    "Lemma": "lemma",
    "Theorem": "theorem",
    "Corollary": "corollary",
}


def section_numbers() -> dict[str, str]:
    """Map each section label (\\label{sec:...} right after a \\section) to its printed number, e.g. "2.3"."""
    out: dict[str, str] = {}
    chap = sec = 0
    for path in chapter_files():
        lines = strip_comments(path.read_text()).split("\n")
        for i, line in enumerate(lines):
            m = re.match(r"\\chapter(\*?)", line.strip())
            if m:
                if not m.group(1):
                    chap += 1
                    sec = 0
            elif re.match(r"\\section\{", line.strip()):
                sec += 1
                nxt = lines[i + 1].strip() if i + 1 < len(lines) else ""
                lab = re.match(r"\\label\{(sec:[^}]+)\}", nxt)
                if lab:
                    out[lab.group(1)] = f"{chap}.{sec}"
    return out


def chapter_numbers() -> dict[str, int]:
    """Map each chapter label (\\label{ch:...}) to its printed chapter number."""
    out: dict[str, int] = {}
    n = 0
    for path in chapter_files():
        text = strip_comments(path.read_text())
        for m in re.finditer(r"\\chapter(\*?)(?:\[[^\]]*\])?\{|\\label\{(ch:[^}]+)\}", text):
            if m.group(0).startswith("\\chapter"):
                if not m.group(1):
                    n += 1
            else:
                out[m.group(2)] = n
    return out


class Converter:
    def __init__(self, registry: dict):
        self.chapters = chapter_numbers()
        self.sections = section_numbers()
        self.items = {i["id"]: i for i in registry["items"]}
        self.by_number = {(i["type"], i["number"]): i["id"] for i in registry["items"]}

    # -- references -------------------------------------------------------------------------
    def ref(self, label: str) -> str:
        if label in self.chapters:
            n = self.chapters[label]
            return f'<a class="chap-link" href="#ch-{n}">{n}</a>'
        if label.startswith("sec:"):
            return f'<a class="chap-link" href="#{label}">{self.sections.get(label, "?")}</a>'
        item = self.items.get(label)
        if not item:
            return f'<span class="unresolved">{html.escape(label)}</span>'
        return (
            f'<span class="ref-link" data-ref-id="{label}" tabindex="0">{item["number"]}</span>'
        )

    def linkify_numbers(self, text: str) -> str:
        """`Theorem~8.1` -> `Theorem~\\ref{thm:...}` (also `Theorems~12.1 and~12.2`)."""

        def one(typ: str, num: str) -> str:
            label = self.by_number.get((TYPE_WORD[typ], num))
            return f"\\ref{{{label}}}" if label else num

        def repl(m: re.Match) -> str:
            typ, n1, n2 = m.group(1), m.group(2), m.group(4)
            out = f"{typ}{m.group(0)[len(typ):m.start(2) - m.start(0)]}{one(typ, n1)}"
            if n2:
                out += f"{m.group(3)}{one(typ, n2)}"
            return out

        pattern = r"(Definition|Axiom|Lemma|Theorem|Corollary)s?~(\d+\.\d+)((?:\s+and~|\s*,\s*~?)(\d+\.\d+))?"
        return re.sub(pattern, repl, text)

    # -- inline text ------------------------------------------------------------------------
    def inline(self, tex: str) -> str:
        out, pos = [], 0
        for m in re.finditer(r"(?<!\\)\$(.+?)(?<!\\)\$", tex, flags=re.S):
            out.append(self.text(tex[pos : m.start()]))
            out.append("$" + html.escape(m.group(1), quote=False) + "$")
            pos = m.end()
        out.append(self.text(tex[pos:]))
        return "".join(out)

    def text(self, s: str) -> str:
        s = self.linkify_numbers(s)
        res, i = [], 0
        while i < len(s):
            ch = s[i]
            if ch == "\\":
                m = re.match(r"\\([A-Za-z]+)", s[i:])
                if m:
                    name = m.group(1)
                    j = i + len(m.group(0))
                    if name in ("emph", "textit", "textbf", "texttt", "ref") and j < len(s) and s[j] == "{":
                        arg, k = read_group(s, j)
                        if name == "ref":
                            res.append(self.ref(arg.strip()))
                        else:
                            tag = {"emph": "em", "textit": "em", "textbf": "strong", "texttt": "code"}[name]
                            res.append(f"<{tag}>{self.text(arg)}</{tag}>")
                        i = k
                        continue
                    if name in ("ldots", "dots"):
                        res.append("…")
                    elif name in ("medskip", "smallskip", "bigskip", "noindent", "par"):
                        pass
                    elif name in ("label", "addcontentsline"):
                        k = j
                        while k < len(s) and s[k] == "{":
                            _, k = read_group(s, k)
                        i = k
                        continue
                    else:
                        res.append(html.escape("\\" + name))
                    i = j
                    continue
                nxt = s[i + 1] if i + 1 < len(s) else ""
                if nxt == "\\":
                    res.append("<br>")
                elif nxt in "&%_#{}":
                    res.append(html.escape(nxt))
                elif nxt in ", ;:!":
                    res.append(" " if nxt != "," else "\u2009")
                else:
                    res.append(html.escape(nxt))
                i += 2
                continue
            res.append(html.escape(ch, quote=False))
            i += 1
        t = "".join(res)
        t = t.replace("~", "\u00a0").replace("---", "—").replace("--", "–")
        t = t.replace("``", "“").replace("''", "”")
        return t

    # -- tables -----------------------------------------------------------------------------
    def table(self, body: str) -> dict:
        m = re.search(r"\\begin\{tabularx\}", body)
        pos = m.end()
        _, pos = read_group(body, body.index("{", pos))
        _, pos = read_group(body, body.index("{", pos))
        end = body.index("\\end{tabularx}")
        core = body[pos:end]
        core = re.sub(r"\\(toprule|midrule|bottomrule)", "", core)
        rows = [r.strip() for r in re.split(r"\\\\(?![A-Za-z])", core) if r.strip()]
        cells = [[self.inline(re.sub(r"^\\textbf\{(.*)\}$", r"\1", c.strip(), flags=re.S)) for c in r.split("&")] for r in rows]
        return {"t": "table", "head": cells[0], "rows": cells[1:]}

    # -- formal items -----------------------------------------------------------------------
    def fitch(self, proof: str) -> list[dict]:
        lines, pos = [], 0
        while True:
            m = re.search(r"\\fline\{", proof[pos:])
            if not m:
                return lines
            start = pos + m.end() - 1
            args = []
            for _ in range(3):
                arg, start = read_group(proof, start)
                args.append(arg)
                if len(args) < 3:
                    start = proof.index("{", start)
            pos = start
            num, formula, just = args
            depth = 0
            while True:
                dm = re.match(r"\\f([abc])(?:\\[,; ])*", formula)
                if not dm:
                    break
                depth += "abc".index(dm.group(1)) + 1
                formula = formula[dm.end():]
            lines.append(
                {
                    "n": num.strip(),
                    "depth": depth,
                    "formula": formula.strip(),
                    "just": self.inline(just.replace("\\;", " ")),
                }
            )


def tex_math(tex: str) -> str:
    return tex.replace("multline*", "gather*")


def convert(registry: dict) -> list[dict]:
    conv = Converter(registry)
    formal_labels = set(conv.items)
    chapters: list[dict] = []
    chap_no = 0
    cur: dict | None = None

    def add(block: dict) -> None:
        nonlocal cur
        if cur is None:
            cur = {"id": "ch-0", "number": 0, "title": "", "blocks": []}
            chapters.append(cur)
        cur["blocks"].append(block)

    for path in chapter_files():
        lines = strip_comments(path.read_text()).split("\n")
        i, para = 0, []

        def flush() -> None:
            if para:
                text = " ".join(l.strip() for l in para).strip()
                if text:
                    add({"t": "p", "html": conv.inline(text)})
                para.clear()

        while i < len(lines):
            line = lines[i].strip()
            m = re.match(r"\\chapter(\*?)(?:\[[^\]]*\])?\{", line)
            if m:
                flush()
                title, _ = read_group(line, m.end() - 1)
                if not m.group(1):
                    chap_no += 1
                cur = {
                    "id": f"ch-{chap_no if not m.group(1) else 0}",
                    "number": chap_no if not m.group(1) else 0,
                    "title": conv.inline(title),
                    "blocks": [],
                }
                chapters.append(cur)
            elif re.match(r"\\section\*?\{", line):
                flush()
                block = {"t": "h2", "html": conv.inline(read_group(line, line.index("{"))[0])}
                nxt = lines[i + 1].strip() if i + 1 < len(lines) else ""
                lab = re.match(r"\\label\{(sec:[^}]+)\}", nxt)
                if lab:
                    block["id"] = lab.group(1)
                add(block)
            elif re.match(r"\\(sketchfig|sketchalong|proofhint)\{", line):
                flush()
                cmd = re.match(r"\\(\w+)", line).group(1)
                j, joined = i, line
                while True:
                    try:
                        groups, pos = [], joined.index("{")
                        for _ in range(3 if cmd == "sketchfig" else 1):
                            g, pos = read_group(joined, pos)
                            groups.append(g)
                            if len(groups) < (3 if cmd == "sketchfig" else 1):
                                pos = joined.index("{", pos)
                        break
                    except ValueError:
                        j += 1
                        joined += " " + lines[j].strip()
                i = j
                if cmd == "sketchfig":
                    name, cap, alt = groups
                    add({"t": "figure", "src": f"figures/{name}.svg", "caption": conv.inline(" ".join(cap.split())), "alt": " ".join(alt.split())})
                else:
                    add({"t": "sketch" if cmd == "sketchalong" else "hint", "html": conv.inline(" ".join(groups[0].split()))})
            elif re.match(r"\\paragraph\{", line):
                flush()
                add({"t": "h4", "html": conv.inline(read_group(line, line.index("{"))[0])})
            elif re.match(r"\\beat\{", line):
                flush()
                pos = read_group(line, line.index("{"))[1]
                heading = read_group(line, line.index("{", pos))[0]
                rest = line[line.index("{", pos) + len(heading) + 2:].strip()
                if heading.strip():
                    add({"t": "h3", "html": conv.inline(heading)})
                if rest:
                    para.append(rest)
            elif line.startswith("\\addcontentsline") or line.startswith("\\label") or not line:
                if not line:
                    flush()
            elif line.startswith("\\begin{formalbox}"):
                flush()
                j = i
                while "\\end{formalbox}" not in lines[j]:
                    j += 1
                block = "\n".join(lines[i : j + 1])
                label = re.search(r"\\label\{([^}]+)\}", block).group(1)
                assert label in formal_labels, label
                box_title = read_group(line, line.index("{", len("\\begin{formalbox}")))[0]
                add({"t": "formal", "id": label, "title": box_title})
                i = j
            elif line.startswith("\\begin{center}"):
                flush()
                j = i
                while "\\end{center}" not in lines[j]:
                    j += 1
                add(conv.table("\n".join(lines[i : j + 1])))
                i = j
            elif re.match(r"\\begin\{(enumerate|itemize)\}", line):
                flush()
                env = re.match(r"\\begin\{(enumerate|itemize)\}", line).group(1)
                j = i
                while f"\\end{{{env}}}" not in lines[j]:
                    j += 1
                body = "\n".join(lines[i + 1 : j])
                parts = [p.strip() for p in re.split(r"\\item\b", body)[1:]]
                add(
                    {
                        "t": "list",
                        "ordered": env == "enumerate",
                        "items": [conv.inline(" ".join(p.split())) for p in parts],
                    }
                )
                i = j
            elif line.startswith("\\["):
                flush()
                j = i
                while "\\]" not in lines[j]:
                    j += 1
                tex = "\n".join(lines[i : j + 1]).strip()[2:-2]
                add({"t": "math", "tex": tex.strip()})
                i = j
            else:
                para.append(lines[i])
            i += 1
        flush()
    return chapters


REPO_URL = "https://github.com/ghemrich/sheep-teaser"


def lean_snippets() -> dict:
    """Source of every Lean declaration that carries a [LaTeX: id] tag, for the reader's 'Show Lean code' fold.

    A snippet is the blank-line-delimited block around the declaration (doc comment, signature and proof);
    several ids may share one block (for example the three order axioms are fields of one structure)."""
    lines: dict[str, list[str]] = {}
    snippets: dict[str, dict] = {}
    items: dict[str, list[str]] = {}
    for d in sorted(scan_sources(), key=lambda d: (d["file"], d["line"])):
        src = lines.setdefault(d["file"], (ROOT / "lean" / d["file"]).read_text().splitlines())
        start = d["line"] - 1
        while start > 0 and src[start - 1].strip():
            start -= 1
        end = d["line"] - 1
        while end + 1 < len(src) and src[end + 1].strip():
            end += 1
        key = f"{d['file']}:{start + 1}"
        snippets[key] = {"file": d["file"], "start": start + 1, "end": end + 1, "code": "\n".join(src[start : end + 1])}
        if key not in items.setdefault(d["latex_id"], []):
            items[d["latex_id"]].append(key)
    return {"repo": REPO_URL, "snippets": snippets, "items": items}


def notation_cards() -> dict:
    """Plain-words cards for the primitive symbols (forall, in, ...) that have no formal box of their own."""
    sections = section_numbers()
    cards = json.loads((ROOT / "monograph" / "notation.json").read_text())
    for c in cards:
        if c["see"] not in sections:
            sys.exit(f"notation {c['id']}: unknown section label {c['see']}")
        c["see_number"] = sections[c["see"]]
    return {f"notation:{c['id']}": c for c in cards}


def main() -> None:
    registry = json.loads((DATA / "registry.json").read_text())
    for it in registry["items"]:
        it["latex_body"] = tex_math(it["latex_body"])
    conv = Converter(registry)
    for it in registry["items"]:
        it["proof_lines"] = conv.fitch(it.get("latex_proof", ""))
        it["latex_proof"] = ""
    manifest = json.loads((DATA / "lean_proof_manifest.json").read_text())
    graph = json.loads((DATA / "dependency_graph.json").read_text())
    for node in graph["nodes"]:
        node["latex_body"] = ""
    payload = {
        "registry": registry,
        "manifest": manifest,
        "graph": graph,
        "mermaid": (DATA / "dependency_graph.mmd").read_text(),
        "macros": registry["katex_macros"],
        "lean": lean_snippets(),
        "notation": notation_cards(),
        "content": {"chapters": convert(registry)},
    }
    out = ROOT / "web" / "data.js"
    out.write_text(
        "// Generated by scripts/build_web_data.py. Do not edit.\n"
        "window.MONOGRAPH_DATA = " + json.dumps(payload, ensure_ascii=False, separators=(",", ":")) + ";\n"
    )
    nblocks = sum(len(c["blocks"]) for c in payload["content"]["chapters"])
    print(f"wrote web/data.js: {len(payload['content']['chapters'])} chapters, {nblocks} blocks, {out.stat().st_size // 1024} KiB")


if __name__ == "__main__":
    sys.exit(main())
