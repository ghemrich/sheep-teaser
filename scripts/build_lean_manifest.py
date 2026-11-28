#!/usr/bin/env python3
"""Export data/lean_proof_manifest.json (Contract B of the pipeline).

Every Lean declaration carries a doc-comment tag `[LaTeX: <id>]`. This script
  1. maps every id of data/registry.json to its Lean declaration(s) and fails on gaps or stray tags,
  2. rejects `sorry`, `admit` and `axiom` in the Lean sources,
  3. with --axioms, runs `#print axioms` for every theorem and allows only the three standard
     axioms (propext, Classical.choice, Quot.sound),
  4. with --check, compares the result with the committed manifest instead of writing it.

Run `lake build` in lean/ first.
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LEAN = ROOT / "lean"
ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}

TAG_RE = re.compile(r"\[LaTeX:\s*([A-Za-z_:0-9]+)\]")
DECL_RE = re.compile(
    r"^(?:@\[[^\]]*\]\s*)?(?:(?:noncomputable|private|protected)\s+)*"
    r"(theorem|lemma|def|abbrev|structure|inductive|instance|class)\s+([^\s:({\[]+)"
)
FIELD_RE = re.compile(r"^\s+([A-Za-z_][A-Za-z_0-9₀-₉']*)\s*:")


def strip_comments(text: str) -> str:
    text = re.sub(r"/-.*?-/", "", text, flags=re.S)
    return re.sub(r"--[^\n]*", "", text)


def scan_sources() -> list[dict]:
    decls: list[dict] = []
    for path in sorted((LEAN / "WolvesSheep").glob("*.lean")):
        text = path.read_text()
        lines = text.splitlines()
        for m in re.finditer(r"/--(.*?)-/[ \t]*\n(?P<decl>[^\n]*)", text, flags=re.S):
            tags = TAG_RE.findall(m.group(1))
            if not tags:
                continue
            line_no = text.count("\n", 0, m.start("decl")) + 1
            decl_line = m.group("decl")
            if decl_line.lstrip().startswith("@[") and not DECL_RE.match(decl_line):
                decl_line = lines[line_no]
                line_no += 1
            namespaces = []
            for ln in lines[: line_no - 1]:
                ns = re.match(r"namespace\s+(\S+)", ln)
                if ns:
                    namespaces.append(ns.group(1))
                elif re.match(r"end\s+\S+", ln) and namespaces:
                    namespaces.pop()
            structure = next(
                (
                    re.match(r"structure\s+(\S+)", ln).group(1)
                    for ln in reversed(lines[: line_no - 1])
                    if re.match(r"structure\s+\S+", ln)
                ),
                None,
            )
            prefix = ".".join(namespaces)
            dm = DECL_RE.match(decl_line)
            if dm:
                kind, name = dm.group(1), dm.group(2)
            else:
                fm = FIELD_RE.match(decl_line)
                if not fm or not structure:
                    sys.exit(f"{path.name}:{line_no}: cannot resolve declaration for tags {tags}")
                kind, name = "field", f"{structure}.{fm.group(1)}"
            full = f"{prefix}.{name}" if prefix else name
            for tag in tags:
                decls.append(
                    {
                        "latex_id": tag,
                        "lean_decl": full,
                        "kind": kind,
                        "file": f"WolvesSheep/{path.name}",
                        "line": line_no,
                    }
                )
    return decls


def check_forbidden() -> list[str]:
    bad = []
    for path in sorted((LEAN / "WolvesSheep").glob("*.lean")) + [LEAN / "WolvesSheep.lean"]:
        code = strip_comments(path.read_text())
        for word in ("sorry", "admit", "axiom"):
            for m in re.finditer(r"\b%s\b" % word, code):
                line = code.count("\n", 0, m.start()) + 1
                bad.append(f"{path.name}:{line}: forbidden `{word}`")
    return bad


def check_axioms(decls: list[dict]) -> list[str]:
    theorems = sorted({d["lean_decl"] for d in decls if d["kind"] in ("theorem", "lemma")})
    src = "import WolvesSheep\n" + "".join(f"#print axioms {t}\n" for t in theorems)
    with tempfile.NamedTemporaryFile("w", suffix=".lean", dir=LEAN, delete=False) as fh:
        fh.write(src)
        tmp = Path(fh.name)
    try:
        out = subprocess.run(
            ["lake", "env", "lean", str(tmp)], cwd=LEAN, capture_output=True, text=True
        )
    finally:
        tmp.unlink()
    problems = []
    seen = 0
    for line in out.stdout.splitlines():
        m = re.match(r"'(.+)' depends on axioms: \[(.*)\]", line)
        if m:
            seen += 1
            extra = {a.strip() for a in m.group(2).split(",")} - ALLOWED_AXIOMS
            if extra:
                problems.append(f"{m.group(1)} uses {sorted(extra)}")
        elif "does not depend on any axioms" in line:
            seen += 1
    if out.returncode != 0 or seen != len(theorems):
        problems.append(f"axiom check failed ({seen}/{len(theorems)} theorems):\n{out.stdout}{out.stderr}")
    return problems


def build(with_axioms: bool) -> dict:
    registry = json.loads((ROOT / "data" / "registry.json").read_text())
    decls = scan_sources()
    errors = check_forbidden()
    by_id: dict[str, list[dict]] = {}
    for d in decls:
        by_id.setdefault(d["latex_id"], []).append(d)
    reg_ids = {i["id"] for i in registry["items"]}
    errors += [f"tag for unknown id {i}" for i in sorted(set(by_id) - reg_ids)]
    mappings = []
    for item in registry["items"]:
        found = by_id.get(item["id"])
        if not found:
            errors.append(f"no Lean declaration for {item['id']}")
            continue
        primary = next((d for d in found if d["kind"] in ("theorem", "lemma")), found[0])
        if item["type"] in ("lemma", "theorem", "corollary"):
            if primary["kind"] not in ("theorem", "lemma"):
                errors.append(f"{item['id']}: no theorem among {[d['lean_decl'] for d in found]}")
            status = "verified_zero_sorry"
        elif item["type"] == "axiom":
            status = "hypothesis"
        else:
            status = "defined"
        mappings.append(
            {
                "latex_id": item["id"],
                "lean_decl": primary["lean_decl"],
                "lean_decls": [d["lean_decl"] for d in found],
                "file": primary["file"],
                "line": primary["line"],
                "status": status,
            }
        )
    if with_axioms:
        errors += check_axioms(decls)
    if errors:
        sys.exit("\n".join(errors))
    toolchain = (LEAN / "lean-toolchain").read_text().strip()
    return {"lean_toolchain": toolchain, "zero_sorry_verified": True, "mappings": mappings}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--axioms", action="store_true", help="run #print axioms (needs lake build)")
    ap.add_argument("--check", action="store_true", help="compare with the committed manifest")
    args = ap.parse_args()
    manifest = build(args.axioms)
    text = json.dumps(manifest, indent=2, ensure_ascii=False) + "\n"
    target = ROOT / "data" / "lean_proof_manifest.json"
    if args.check:
        if not target.exists() or target.read_text() != text:
            sys.exit("data/lean_proof_manifest.json is out of date")
        print("manifest up to date")
        return
    target.write_text(text)
    print(f"wrote {target.relative_to(ROOT)}: {len(manifest['mappings'])} mappings")


if __name__ == "__main__":
    main()
