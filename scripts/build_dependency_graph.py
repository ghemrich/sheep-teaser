#!/usr/bin/env python3
"""Build data/dependency_graph.json and data/dependency_graph.mmd (WEB_STEP_01).

Inputs : data/registry.json (Stage 1), data/lean_proof_manifest.json (Stage 2)
Outputs: the dependency DAG with an audit report, and a Mermaid rendering of it.
Exit status is non-zero if the graph is not a DAG or has a forward reference.
"""

from __future__ import annotations

import json
import sys
from collections import deque
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"

ACTS = [
    ("Act I: Foundations", range(2, 5), "#e3f2fd", "#1565c0"),
    ("Act II: Dynamics and Symmetry", range(5, 7), "#e8f5e9", "#2e7d32"),
    ("Act III: Structure, Knowledge and Deadlock", range(7, 11), "#fff3e0", "#e65100"),
    ("Act IV: Games and Regimes", range(11, 13), "#f3e5f5", "#6a1b9a"),
]
SHAPES = {
    "definition": ("([", "])"),
    "axiom": ("{{", "}}"),
    "lemma": ("[", "]"),
    "theorem": ("[[", "]]"),
    "corollary": ("[/", "/]"),
}
RELATION = {
    "definition": "uses_definition",
    "axiom": "applies_axiom",
    "lemma": "cites_theorem",
    "theorem": "cites_theorem",
    "corollary": "cites_theorem",
}


def act_of(chapter: int) -> int:
    for n, (_, chapters, _, _) in enumerate(ACTS):
        if chapter in chapters:
            return n
    return 0


def mmd_id(label: str) -> str:
    return label.replace(":", "_")


def build() -> dict:
    registry = json.loads((DATA / "registry.json").read_text())
    manifest = json.loads((DATA / "lean_proof_manifest.json").read_text())
    lean = {m["latex_id"]: m for m in manifest["mappings"]}
    items = registry["items"]
    index = {it["id"]: n for n, it in enumerate(items)}

    nodes, edges = [], []
    for n, it in enumerate(items):
        if it["id"] not in lean:
            sys.exit(f"{it['id']}: missing in lean_proof_manifest.json")
        m = lean[it["id"]]
        nodes.append(
            {
                "id": it["id"],
                "type": it["type"],
                "chapter": it["chapter"],
                "number": it["number"],
                "order_index": n,
                "title": it["title"],
                "latex_body": it["latex_body"],
                "lean_theorem": m["lean_decl"],
                "lean_status": m["status"],
                "in_degree": 0,
                "out_degree": 0,
            }
        )
    for it in items:
        for dep in it["dependencies"]:
            if dep not in index:
                sys.exit(f"{it['id']}: unknown dependency {dep}")
            edges.append(
                {
                    "source": dep,
                    "target": it["id"],
                    "relation": RELATION[items[index[dep]]["type"]],
                }
            )
    succ: dict[str, set[str]] = {n["id"]: set() for n in nodes}
    for e in edges:
        succ[e["source"]].add(e["target"])

    def reachable(start: str) -> set[str]:
        seen, stack = set(), [start]
        while stack:
            for nxt in succ[stack.pop()]:
                if nxt not in seen:
                    seen.add(nxt)
                    stack.append(nxt)
        return seen

    # An edge is redundant if its target is also reachable through another successor.
    for e in edges:
        e["in_reduction"] = not any(
            w != e["target"] and e["target"] in reachable(w) for w in succ[e["source"]]
        )
    by_id = {n["id"]: n for n in nodes}
    for e in edges:
        by_id[e["source"]]["out_degree"] += 1
        by_id[e["target"]]["in_degree"] += 1

    violations = [
        [e["source"], e["target"]] for e in edges if index[e["source"]] >= index[e["target"]]
    ]
    indeg = {n["id"]: n["in_degree"] for n in nodes}
    queue = deque(i for i, d in indeg.items() if d == 0)
    seen = 0
    while queue:
        cur = queue.popleft()
        seen += 1
        for e in edges:
            if e["source"] == cur:
                indeg[e["target"]] -= 1
                if indeg[e["target"]] == 0:
                    queue.append(e["target"])
    cyclic = sorted(i for i, d in indeg.items() if d > 0)
    audit = {
        "total_nodes": len(nodes),
        "total_edges": len(edges),
        "edges_in_transitive_reduction": sum(e["in_reduction"] for e in edges),
        "is_dag": seen == len(nodes),
        "cycles_detected": [cyclic] if cyclic else [],
        "forward_reference_violations": violations,
    }
    return {"nodes": nodes, "edges": edges, "audit_report": audit}


def mermaid(graph: dict) -> str:
    lines = ["graph TD"]
    for n, (_, _, fill, stroke) in enumerate(ACTS):
        lines.append(f"  classDef act{n} fill:{fill},stroke:{stroke},color:#111")
    # Layered top-down by dependency depth; the act is the fill colour, the chapter the number prefix.
    for node in graph["nodes"]:
        open_, close = SHAPES[node["type"]]
        mark = " ✓" if node["lean_status"] == "verified_zero_sorry" else ""
        title = node["title"].replace('"', "'")
        for tex, plain in (("$", ""), ("\\", ""), ("{", ""), ("}", ""), ("_", " ")):
            title = title.replace(tex, plain)
        label = f'{node["number"]} {title}{mark}'
        lines.append(f'  {mmd_id(node["id"])}{open_}"{label}"{close}:::act{act_of(node["chapter"])}')
    drawn = [e for e in graph["edges"] if e["in_reduction"]]
    lines.insert(1, f"  %% {len(drawn)} of {len(graph['edges'])} dependencies drawn (transitive reduction)")
    for e in drawn:
        lines.append(f"  {mmd_id(e['source'])} --> {mmd_id(e['target'])}")
    for node in graph["nodes"]:
        if node["lean_status"] == "verified_zero_sorry":
            lines.append(f"  style {mmd_id(node['id'])} stroke:#2e7d32,stroke-width:3px")
    return "\n".join(lines) + "\n"


def main() -> None:
    graph = build()
    (DATA / "dependency_graph.json").write_text(
        json.dumps(graph, indent=2, ensure_ascii=False) + "\n"
    )
    (DATA / "dependency_graph.mmd").write_text(mermaid(graph))
    audit = graph["audit_report"]
    print(
        f"nodes={audit['total_nodes']} edges={audit['total_edges']} "
        f"is_dag={audit['is_dag']} forward_violations={len(audit['forward_reference_violations'])}"
    )
    if not audit["is_dag"] or audit["forward_reference_violations"]:
        sys.exit("dependency graph is not a valid DAG")


if __name__ == "__main__":
    main()
