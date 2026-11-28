# sheep-teaser

> [!WARNING]
> **Heavily work in progress.** So far a human has reviewed only chapter 1 of the book. Everything else (the other chapters,
> the drawings, the Lean statements, the reader) is unreviewed output of an AI-assisted process, and the chapters are still
> being rewritten one step at a time. Expect mistakes.

[![CI](https://github.com/ghemrich/sheep-teaser/actions/workflows/ci.yml/badge.svg)](https://github.com/ghemrich/sheep-teaser/actions/workflows/ci.yml)

**Live reader:** https://ghemrich.github.io/sheep-teaser/

A formal reconstruction of the *"99 Wolves and 1 Sheep"* (and *"100 Tigers and 1 Sheep"*) brain teaser.

## About this project (please read)

This is a **hobby experiment**: a person with a little background in math and software, trying out his wings
and checking what an AI assistant (GitHub Copilot) can do. Nearly all text, code, figures and proofs here were produced
together with the AI, and reviewed only by me, an enthusiastic amateur.

It is also **heavily work in progress**: so far a human has reviewed only chapter 1 of the book; all other chapters, the
drawings, the Lean statements and the reader are unreviewed.

Please do **not** read it as a high-end, strict or professional work. It has not been peer-reviewed, the prose and the
pedagogy are an experiment in tone, and there are surely mistakes, rough edges and questionable choices. The Lean
files check that the stated theorems follow from the stated definitions; whether those definitions capture the puzzle
faithfully is a modelling judgment that nobody qualified has reviewed. Feedback and corrections are very welcome.

## Thesis

The textbook solution ("odd number of wolves: the sheep is eaten; even: it survives") uses backward induction.
That method is only defined if the puzzle is extended in **two independent ways**:

1. **Structural:** a strict total order on the wolves, so that it is always defined whose turn it is.
2. **Epistemic:** every wolf can observe the exact number of wolves (perfect information).

Without the order, symmetric wolves either all wait (deadlock) or all eat (collision).
With the order but only an "is another wolf alive?" sensor, the rational policy is the *last-wolf rule* and the sheep survives for every n ≥ 2.

The informal argument is in [docs/source/argument.md](docs/source/argument.md).

## Deliverables

| Stage | Output | Location | Status |
|---|---|---|---|
| 1 | LaTeX monograph (13 chapters) + `registry.json` | [monograph/](monograph), [data/registry.json](data/registry.json) | done |
| 2 | Lean 4 proofs, zero `sorry`, zero `axiom` | [lean/](lean), [data/lean_proof_manifest.json](data/lean_proof_manifest.json) | done |
| 3 | Dependency DAG + interactive web reader | [web/](web), [data/dependency_graph.json](data/dependency_graph.json) | done |

See [docs/PLAN.md](docs/PLAN.md) for the repository layout, data contracts and workflow, and
[CONTRIBUTING.md](CONTRIBUTING.md) for the quality gates.

## Build the monograph

Requires a TeX Live installation with `pdflatex`, `tcolorbox` and `hyperref`, and Python 3.

```
make -C monograph            # builds monograph/main.pdf
python3 scripts/audit_monograph.py   # definition-before-use, no prose in formal boxes, four beats
python3 scripts/build_registry.py    # regenerates data/registry.json (needs main.aux from the build)
python3 scripts/build_figures.py     # TikZ figures -> web/figures/*.svg (needs the standalone class and pdftocairo)
```

The style rules for the prose and the figures are in [docs/STYLE.md](docs/STYLE.md).

## Build the Lean proofs

Requires [elan](https://github.com/leanprover/elan); Mathlib is fetched from its cache.

```
cd lean && lake build
python3 scripts/build_lean_manifest.py --axioms   # data/lean_proof_manifest.json
```

## Interactive reader

Open [web/index.html](web/index.html) in a browser (no build step, works from `file://`; KaTeX and Mermaid
are loaded from a CDN). Hover over any reference or defined symbol for a Wikipedia-style preview with the
statement, the Lean 4 badge and upstream dependencies; click to pin; each box and each hover card has a collapsed "Show Lean code" fold with the
corresponding Lean declaration and a link to its lines on GitHub; switch to the dependency graph to
highlight ancestors and descendants of any item.

```
python3 scripts/build_dependency_graph.py   # data/dependency_graph.{json,mmd}
python3 scripts/build_web_data.py           # web/data.js
PLAYWRIGHT_PATH=/path/to/node_modules/playwright node web/tests/smoke.mjs   # browser smoke test
```

## Repository layout

```
docs/source/     original informal argument (md, pdf)
docs/pipeline/   prompt-program specifications for each stage
monograph/       LaTeX sources and Makefile
lean/            Lean 4 project
web/             static web reader
data/            registry.json, lean_proof_manifest.json, dependency_graph.*
scripts/         validation and build helpers
```

## License

Code: [MIT](LICENSE). Text, documentation and the monograph: [CC BY 4.0](LICENSE-TEXT.txt).
