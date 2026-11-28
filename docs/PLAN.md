# Project plan

## Source material

| File | Role |
|---|---|
| [source/argument.md](source/argument.md), [source/argument.pdf](source/argument.pdf) | Informal argument; the content the monograph formalizes |
| [pipeline/00_ORCHESTRATOR_AND_README.md](pipeline/00_ORCHESTRATOR_AND_README.md) | Thesis, data contracts, run order |
| [pipeline/01_latex_monograph.md](pipeline/01_latex_monograph.md) | Stage 1 spec |
| [pipeline/02_lean4_verification.md](pipeline/02_lean4_verification.md) | Stage 2 spec |
| [pipeline/03_dependency_and_web_reader.md](pipeline/03_dependency_and_web_reader.md) | Stage 3 spec |

## Path mapping

The stage specs name their outputs relative to a flat repository root. The files are placed as follows
(the specs themselves are kept unmodified):

| Spec path | Repository path |
|---|---|
| `main.tex`, `ch*.tex`, `Makefile` | `monograph/` |
| `registry.json` | `data/registry.json` |
| `lakefile.lean`, `lean-toolchain`, `WolvesSheep/*.lean` | `lean/` |
| `lean_proof_manifest.json` | `data/lean_proof_manifest.json` |
| `dependency_graph.json`, `dependency_graph.mmd` | `data/` |
| `web_reader/*` | `web/` |
| `sketchmath.sty` (spec 01B, from the ecosystem repo) | `monograph/sketchmath.sty` (vendored copy) |
| figures (spec 01B `sketchbox` diagrams) | `monograph/figures/*.tex`, built to `web/figures/*.svg` |

## Data flow

```
argument.md -> [Stage 1] monograph/*.tex -> data/registry.json
data/registry.json -> [Stage 2] lean/WolvesSheep/*.lean -> data/lean_proof_manifest.json
registry + manifest -> [Stage 3] data/dependency_graph.* + web/
```

## Milestones

Each milestone is one GitHub issue, developed on a feature branch and merged through a pull request.

1. **M0 Scaffold:** layout, licenses, CI skeleton. *Done.*
2. **M1 Monograph:** STEP_01..STEP_08 (preamble, 13 chapters, Makefile, registry). *Done.*
3. **M2 Lean:** LEAN_STEP_01..06 (project, symmetry, impossibility, deadlock, parity and regimes, manifest). *Done.*
4. **M3 Web reader:** WEB_STEP_01..04 (DAG with cycle validation, shell, hover engine, audit). *Done.*
5. **M4 Release:** CI for all stages, GitHub Pages deployment of `web/`, tagged `v0.1.0`. *Done.*
6. **M5 Warm upgrade:** [pipeline/01B_latex_monograph_warm_upgrade.md](pipeline/01B_latex_monograph_warm_upgrade.md): five beats, humor and hand-drawn
   figures in the PDF and the reader, formal layer frozen. Style rules: [STYLE.md](STYLE.md). *Done, released as v0.2.0.*

## Related repository

The pedagogy, the hand-drawn visual system and a brainteaser generator are developed in the separate repository
`intuitive-formalism` (private for now). This repository is its flagship: it vendors `sketchmath.sty` and will
adopt the shared package once a release exists.

## Conventions

- Branches: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`; `main` is protected by CI once it exists.
- Commits: Conventional Commits (`feat:`, `fix:`, `docs:`, `chore:`, `ci:`).
- Cross-stage identifiers are the LaTeX labels (`thm:...`, `def:...`); see the contracts in
  [pipeline/00_ORCHESTRATOR_AND_README.md](pipeline/00_ORCHESTRATOR_AND_README.md).
- Quality gates: `main.pdf` builds, `lake build` passes with no `sorry`/`axiom`, the DAG has no cycles
  or forward references, and the web reader loads without console errors.

## Open points

- **The checkpoint gates of the pipeline specs are binding.** Work one step at a time (`STEP_01`, `LEAN_STEP_01`,
  `UPGRADE_STEP_01`, ...), stop at each checkpoint with a short report, and wait for the author's go-ahead before the
  next step. M1 to M5 were first built in single passes, which was a mistake; later changes follow the gates.
- The Lean toolchain in the specs (`v4.14.0`) was a placeholder; the project pins Lean v4.36.0 with the matching Mathlib tag.
- Modelling choices that go beyond the informal argument are listed in chapter 13 of the monograph
  (a waiting wolf ends the internal induction; starvation without grass is a simultaneous global event).
