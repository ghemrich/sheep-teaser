# Changelog

All notable changes to this project are documented here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses semantic versioning.

## [Unreleased]

### Changed
- Disclaimers (README, reader banner, PDF title page, Reader's Note) now also say that the project is heavily work in
  progress and that a human has reviewed only chapter 1.
- Chapter 2, first section: the round-trip drawing now reads the symbols aloud piece by piece so that the reading matches the
  sentence, and the text no longer suggests that the formula says which wolf eats (it only says that exactly one does).

### Changed
- Chapter 2 rebuilt as "From Everyday Words to Exact Symbols": six short rounds (the same sentence three ways, sets,
  predicates and quantifiers, functions, "the", counting and 1/0), each from an everyday sentence through a drawing and a
  small island case to a dictionary, and the five exact definitions at the end, each followed by a "Read aloud" line.
  The meta/object-language remark no longer uses an unexplained notation and says what it means.
- Chapter 10 retitled "When Nobody Moves" (the old title promised four things and listed three).
- Chapter mentions are now `\ref` links: clickable in the PDF and in the reader, including every number in
  "Chapters 4 and 5" (the reader used to link only the first).

### Added
- 8 new drawings for chapter 2 (round trip, sets, predicate, quantifiers, four situations, functions, "the", counting).
- Plain-words hover cards for symbols without a formal box (for all, exists, element of, subset, predicate, ...),
  from `monograph/notation.json`.
- `scripts/check_pdf_web_sync.py`: every piece of reader text must appear in the PDF (run in CI).
- Audit accepts chapters that run several rounds before the exact statements.

### Added
- Web reader: the hover cards have the same collapsed "Show Lean code" fold; opening it pins the card so it stays while the
  code is read.
- Web reader: every boxed item has a collapsed "Show Lean code" fold with its Lean declaration (syntax-highlighted by a
  tiny built-in tokenizer, no dependency) and a link to the exact lines on GitHub. `scripts/build_web_data.py` extracts the
  snippets; the smoke test checks the folds.

## [0.3.0] - 2026-11-28

### Changed
- Rewrote the human layer again. The first upgrade described itself ("a gym", "detective hats", "I promise") and printed
  the writer's scaffolding as headings; this one shows the tone instead: concrete scenes, direct sentences, characters who
  talk, the reader's own doubts as the next section, a failed naive attempt before each tool, and a plain-words paragraph
  after each key result.
- Part headings now say what the part is about; the part number is a hidden marker (`\beat{n}{Heading}`).
- Figure captions are plain; the mountain map is labelled with what the reader meets, not with beat names.
- Formal layer unchanged (66 blocks byte-identical to v0.1.0).

### Added
- `docs/reference/`: the sample text used as the register reference. `docs/STYLE.md` rewritten around "show, never announce".
- Audit: rejects text that describes itself or prints writer-scaffolding (`META_PHRASES`).

## [0.2.1] - 2026-11-28

### Added
- Disclaimer that this is a hobby experiment with an AI assistant and not a professional publication: README section,
  banner in the web reader, line on the title page and a "word of honesty" in the Reader's Note.

## [0.2.0] - 2026-11-28

### Changed
- Warm upgrade of the whole human layer (spec `docs/pipeline/01B_latex_monograph_warm_upgrade.md`): five beats per
  chapter (hook, napkin sketch, toy sandbox, friendly translation, formal summit), a kinder and funnier voice,
  de-jargoned introductions, "How to read this proof like code" hints and a new reading list. In the PDF and in the web reader.
- The formal layer is unchanged: all 66 formal blocks are byte-identical to v0.1.0; `registry.json`, the Lean
  proofs and the dependency graph did not change.

### Added
- 15 hand-drawn figures (`monograph/figures/`, TikZ via `monograph/sketchmath.sty`), shown in the PDF and as SVG in the reader,
  plus "Grab a pencil" boxes.
- `docs/STYLE.md`; `scripts/build_figures.py`; `scripts/check_formal_frozen.py`.
- Audit: five beats in order, figure and alt-text checks, paragraph-length (lightness) limit.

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
