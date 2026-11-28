# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses semantic versioning.

## [0.1.0] - 2026-11-28

### Added
- LaTeX monograph *Wolves, Sheep, and Symmetry: A Formal Reconstruction*: reader's note and 13 chapters,
  66 formal items (40 definitions, 3 axioms, 15 lemmas, 7 theorems, 1 corollary) with Fitch proofs.
- `scripts/audit_monograph.py` (definition-before-use, no prose in formal boxes, four-beat structure) and
  `scripts/build_registry.py` (`data/registry.json`).
- Lean 4 formalization (`lean/`, Lean v4.36.0 and Mathlib v4.36.0): every registry item mapped, no `sorry`,
  no `axiom` declarations, standard axioms only; `data/lean_proof_manifest.json`.
- Dependency DAG (`data/dependency_graph.{json,mmd}`), audited for cycles and forward references.
- Interactive reader (`web/`) with hover previews, Lean 4 badges, search, dark mode and a graph explorer,
  published on GitHub Pages.
- CI for the monograph, the Lean proofs and the reader; release workflow that attaches the PDF.
