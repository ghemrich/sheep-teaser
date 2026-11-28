# Contributing

Issues and pull requests are welcome.

## Workflow

Pipeline work (see `docs/pipeline/`) goes **one step at a time**: do the step, stop at its checkpoint, report, and wait for
the go-ahead before the next one.

1. Open or pick an issue. Work on a branch named `feat/<topic>`, `fix/<topic>` or `docs/<topic>`.
2. Use [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`, `ci:`).
3. Open a pull request against `main`. CI must pass; PRs are squash-merged.

## Quality gates (all run in CI)

| Area | Command | Gate |
|---|---|---|
| Monograph | `python3 scripts/audit_monograph.py && make -C monograph` | no forward references, no prose in formal boxes, PDF builds |
| Registry | `python3 scripts/build_registry.py` | `data/registry.json` is up to date |
| Lean | `cd lean && lake build` then `python3 scripts/build_lean_manifest.py --axioms --check` | no `sorry`/`axiom`, standard axioms only, every registry item mapped |
| Formal layer | `python3 scripts/check_formal_frozen.py v0.1.0` | prose changes must not touch a single formal block (run locally when editing prose) |
| Figures | `python3 scripts/build_figures.py` | every TikZ figure compiles; `web/figures/*.svg` committed |
| Reader | `python3 scripts/build_dependency_graph.py && python3 scripts/build_web_data.py` | graph is a DAG, generated files are up to date |
| Browser | `node web/tests/smoke.mjs` (needs Playwright) | zero console errors, all references resolve |

## Writing prose and figures

Follow [docs/STYLE.md](docs/STYLE.md): five beats per chapter, the voice rules, and the figure conventions.

## Adding or changing a formal item

1. Edit the chapter in `monograph/`; every formal box needs `\label`, `\plain{}`, `\uses{}` (and `\syms{}`
   for definitions), and a Fitch proof for lemmas, theorems and corollaries.
2. Regenerate `data/registry.json`, then add or update the Lean declaration with the doc-comment tag
   `[LaTeX: <label>]`.
3. Regenerate the manifest, the graph and `web/data.js` (commands above) and commit the results.
