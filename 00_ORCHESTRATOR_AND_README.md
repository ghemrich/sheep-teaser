# Wolves & Sheep Formal Monograph — Repository Prompt-Base Orchestrator

## Purpose
This repository contains a **4-file deterministic prompt-program pipeline** engineered for **Claude Sonnet** (with 1M context window) to construct, machine-verify, and publish a complete formal mathematical monograph on the *"99 Wolves and 1 Sheep"* (and *"100 Tigers and 1 Sheep"*) logic puzzle.

## Repository File Map
1. `00_ORCHESTRATOR_AND_README.md` — Master execution guide, cross-stage data contracts, and repository setup.
2. `01_latex_monograph.md` — **Stage 1 Prompt-Program**: Builds the 13-chapter pedagogical + pure-symbolic LaTeX monograph (`main.tex`, `ch01_02.tex` .. `ch13_epilogue.tex`, `Makefile`) and exports `registry.json`.
3. `02_lean4_verification.md` — **Stage 2 Prompt-Program**: Translates `registry.json` into machine-checked **Lean 4** proofs (`lakefile.lean`, `WolvesSheep/*.lean`) with zero `sorry`s and exports `lean_proof_manifest.json`.
4. `03_dependency_and_web_reader.md` — **Stage 3 Prompt-Program**: Generates a verified Directed Acyclic Graph (`dependency_graph.json`, `dependency_graph.mmd`) and builds an interactive **Wikipedia-style hover-preview HTML/JS reader** (`web_reader/index.html`, `app.js`, `styles.css`).

---

## Core Thesis Encoded Across All Stages
The classic textbook parity solution (*"odd number of wolves -> sheep is eaten; even -> sheep survives"* via backward induction) is invalid as stated because the puzzle specifies an **unordered, symmetric set** of agents without sensory primitives. Backward induction is mathematically well-defined **if and only if** two independent extensions are added:
1. **Structural Extension ($\prec_W$):** A strict total order on the wolves inducing a deterministic turn scheduler $\tau(s) = \min_{\prec_W} W(s)$, breaking $\mathrm{Sym}(W)$ automorphism symmetry.
2. **Epistemic Extension ($\mathcal{O}_{\mathrm{count}}$):** An exact cardinality oracle $\mathrm{view}_w(s) = |W(s)|$, rather than blindness ($\mathcal{O}_\emptyset$) or existence-only sensing ($\mathcal{O}_{\mathrm{exist}}$).

Furthermore:
- **Without $\prec_W$ ($|W| \ge 2$):** Symmetric deterministic policies yield either **eternal Coffman deadlock** (all $\texttt{WAIT}$) or **undefined multi-agent collision** (all $\texttt{EAT}$).
- **With $\prec_W$ but only $\mathcal{O}_{\mathrm{exist}}$:** Worst-case (maximin) rationality yields the **Last-Wolf Rule** ($\rho_{\mathrm{last}}$: eat iff alone), keeping the sheep alive for all $n \ge 2$ (both odd and even).

---

## Cross-Stage Data Contracts

### Contract A: `registry.json` (Output of Stage 1 -> Input to Stages 2 & 3)
```json
{
  "monograph_title": "Wolves, Sheep, and Symmetry: A Formal Reconstruction",
  "items": [
    {
      "id": "def:state_space",
      "type": "definition",
      "chapter": 4,
      "number": "4.1",
      "title": "Global State Space",
      "symbols_introduced": ["S", "W(s)", "\\sigma(s)"],
      "dependencies": ["def:entity_set", "def:status_alphabet"],
      "latex_body": "...",
      "plain_summary": "..."
    }
  ]
}
```

### Contract B: `lean_proof_manifest.json` (Output of Stage 2 -> Input to Stage 3)
```json
{
  "lean_toolchain": "leanprover/lean4:v4.14.0",
  "zero_sorry_verified": true,
  "mappings": [
    {
      "latex_id": "thm:equivariant_impossibility",
      "lean_decl": "WolvesSheep.no_equivariant_scheduler",
      "file": "WolvesSheep/Impossibility.lean",
      "status": "verified"
    }
  ]
}
```

---

## How to Run the Pipeline with Claude Sonnet
1. **Stage 1 (LaTeX Monograph):** Open Claude in your repository directory, attach `01_latex_monograph.md`, and send:
   `Execute STEP_01.`
   Review each checkpoint (`STATE_CHECKPOINT_01` .. `08`) and reply `CONTINUE` until `main.pdf` and `registry.json` are generated.
2. **Stage 2 (Lean 4 Formal Verification):** Start a clean session with `registry.json` and `02_lean4_verification.md`, and send:
   `Execute LEAN_STEP_01.`
   Advance through `LEAN_CHECKPOINT_01` .. `06` until `lake build` succeeds with zero `sorry`s and `lean_proof_manifest.json` is written.
3. **Stage 3 (DAG & Interactive Web Reader):** Start a clean session with `registry.json`, `lean_proof_manifest.json`, and `03_dependency_and_web_reader.md`, and send:
   `Execute WEB_STEP_01.`
   Advance through `WEB_CHECKPOINT_01` .. `04` to generate the dependency graph and static HTML/JS reader.
