# Lean 4 formalization

Machine-checked version of every formal item of the monograph (`data/registry.json`).
Toolchain and Mathlib are pinned in `lean-toolchain` and `lake-manifest.json`.

| File | Chapters | Content |
|---|---|---|
| `WolvesSheep/Logic.lean` | 2, 3 | function space, `∃!`, `ι`, Iverson bracket, cardinality, inference rules |
| `WolvesSheep/Basic.lean` | 4, 5 | statuses, entities, states, projections, `apply`, preference, Lemma 5.1 |
| `WolvesSheep/Symmetry.lean` | 6 | `Sym(W)` action, transpositions, automorphism invariance |
| `WolvesSheep/Impossibility.lean` | 7, 8 | strict total orders, scheduler, observation classes, Theorem 8.1, Corollary 8.1 |
| `WolvesSheep/Deadlock.lean` | 9, 10 | information sets, last-wolf rule, Coffman conditions, grassless model |
| `WolvesSheep/ParityAndRegimes.lean` | 11, 12 | game trees, Theorems 11.1, 12.1, 12.2 |

Conventions:

* Every declaration has a doc-comment tag `[LaTeX: <label>]` (1-to-1 traceability).
* No `sorry`, no `admit`, no `axiom` declarations. The order axioms `ax:o1..o3` are fields of the
  structure `STO`, so every theorem that needs an order takes it as an explicit hypothesis.
* `State` carries the invariants of `def:state_space` as fields, so `s ∈ 𝒮` holds by construction.

```
cd lean && lake build
python3 ../scripts/build_lean_manifest.py --axioms   # writes data/lean_proof_manifest.json
```
