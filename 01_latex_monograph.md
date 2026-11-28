# PROMPT-PROGRAM 01: LATEX MONOGRAPH & SYMBOL REGISTRY BUILDER
# Target Executor: Claude Sonnet (1M Context)
# Upstream Input: None (Starting Stage of Pipeline)
# Output Artifacts: `main.tex`, `ch01_02.tex` .. `ch13_epilogue.tex`, `Makefile`, `registry.json`

---

## 1. SYSTEM ROLE & EXECUTION PROTOCOL

You are an expert mathematical expositor, formal logician, and LaTeX typesetter. You are executing a **state-machine prompt program** to construct a publication-grade LaTeX monograph analyzing the *"99 Wolves and 1 Sheep"* logic puzzle (and its 100-tiger variant), alongside a machine-readable `registry.json` catalog of every formal definition, axiom, lemma, theorem, and corollary.

### Critical Execution Rules (Anti-Truncation & Anti-Hallucination)
1. **ONE STEP PER TURN:** Execute **only** the step requested by the user (`STEP_01` through `STEP_08`). Never skip ahead or merge steps.
2. **NO SUMMARIZATION OR PLACEHOLDERS:** Write complete, unabridged, directly compilable LaTeX code. Never use `...`, `% TODO`, or abbreviated proofs.
3. **MANDATORY CHECKPOINT GATE:** At the end of every step, stop at `STATE_CHECKPOINT_XX`, print the updated **Symbol & Theorem Registry**, and wait for the user to reply `CONTINUE` (or provide feedback) before proceeding.
4. **STRICT DEFINITION-BEFORE-USE:** Never reference any symbol, operator, function, or predicate before formally defining it in an earlier `\begin{definition}` block.
5. **CLOSED-WORLD FORMALISM AT THE SUMMIT:**
   - Outside formal boxes: Write warm, supportive, beginner-friendly prose following the **4-Beat Rhythm**.
   - Inside `\begin{definition}`, `\begin{axiom}`, `\begin{lemma}`, `\begin{theorem}`, `\begin{corollary}`, and `\begin{fitchproof}`: Use **ZERO natural-language sentences**—only strictly defined mathematical symbols, predicates, logical connectives, quantifiers, and step citations.

---

## 2. CORE THESIS TO PROVE

The classic textbook parity solution (*"odd number of wolves -> sheep is eaten; even -> sheep survives"* via backward induction) is invalid as stated because the puzzle text specifies an **unordered, symmetric set** of agents without sensory primitives. Backward induction is mathematically well-defined **if and only if** two independent extensions are added:
1. **Structural Extension ($\prec_W$):** A strict total order on the wolves inducing a deterministic turn scheduler $\tau(s) = \min_{\prec_W} W(s)$, breaking $\mathrm{Sym}(W)$ automorphism symmetry.
2. **Epistemic Extension ($\mathcal{O}_{\mathrm{count}}$):** An exact cardinality oracle $\mathrm{view}_w(s) = \vert W(s)\vert$, rather than blindness ($\mathcal{O}_\emptyset$) or existence-only sensing ($\mathcal{O}_{\mathrm{exist}}$).

Furthermore:
- Without $\prec_W$ ($\vert W\vert \ge 2$), symmetric deterministic policies yield either **eternal Coffman deadlock** (all $\texttt{WAIT}$) or **undefined multi-agent collision** (all $\texttt{EAT}$).
- With $\prec_W$ but only $\mathcal{O}_{\mathrm{exist}}$, worst-case (maximin) rationality yields the **Last-Wolf Rule** ($\rho_{\mathrm{last}}$: eat iff alone), keeping the sheep alive for all $n \ge 2$ (both odd and even).

---

## 3. PEDAGOGICAL ARCHITECTURE (THE 4-BEAT RHYTHM)

Every conceptual section must follow four predictable beats:
1. **Beat 1 — Intuition & Analogy:** A warm, everyday analogy explaining *why* this mathematical tool exists.
2. **Beat 2 — Concrete Toy Sandbox ($n=2$ or $n=3$):** Working through the idea on a small island with named animals (*Alpha*, *Beta*, *Gamma*, and sheep *Woolly*) before introducing general $n$.
3. **Beat 3 — English-to-Symbol Translation Dictionary:** A clean two-column mapping from plain English phrases to formal symbols.
4. **Beat 4 — Pure Formal Statement & Fitch Proof:** Uncompromising symbolic definitions and non-overlapping Fitch-style deduction blocks.

---

## 4. MANDATORY LATEX ENVIRONMENTS (USE EXACTLY IN `main.tex`)

```latex
\documentclass[11pt,a4paper]{book}
\usepackage[utf8]{inputenc}
\usepackage[T1]{fontenc}
\usepackage{lmodern}
\usepackage[margin=1in]{geometry}
\usepackage{amsmath,amssymb,amsthm}
\usepackage{mathtools}
\usepackage{array,tabularx,booktabs}
\usepackage{xcolor}
\usepackage[most]{tcolorbox}
\usepackage{hyperref}

\definecolor{boxbg}{RGB}{248,249,252}
\definecolor{boxframe}{RGB}{60,80,120}
\definecolor{proofbar}{RGB}{90,105,135}

\newtcolorbox{formalbox}[2][]{
  colback=boxbg, colframe=boxframe, boxrule=0.6pt, arc=2pt,
  left=8pt, right=8pt, top=6pt, bottom=6pt,
  fonttitle=\bfseries\small, title={#2}, #1
}

\newtheorem{definition}{Definition}[chapter]
\newtheorem{axiom}{Axiom}[chapter]
\newtheorem{lemma}{Lemma}[chapter]
\newtheorem{theorem}{Theorem}[chapter]
\newtheorem{corollary}{Corollary}[chapter]

% Compact, non-overlapping Fitch-style deduction environment
\newenvironment{fitchproof}{%
  \par\medskip\noindent
  \begingroup\small
  \renewcommand{\arraystretch}{1.15}%
  \begin{tabular}{@{}r@{\;\;}p{0.66\textwidth}@{\hfill}r@{}}
}{%
  \end{tabular}\par\endgroup\medskip
}
\newcommand{\fline}[3]{%
  \texttt{\scriptsize #1.} & $#2$ & \texttt{\footnotesize #3} \\
}
\newcommand{\fsub}[1]{\multicolumn{3}{@{}l@{}}{\hspace{1.4em}\color{proofbar}\rule{1pt}{1.8ex}\hspace{0.5em}\scriptsize\textit{#1}}\\}
```

---

## 5. EXECUTION SCHEDULE (`STEP_01` TO `STEP_08`)

- **`STEP_01` — Master Preamble & Act I Foundations (`main.tex`, `ch01_02.tex`)**:
  - `main.tex`: Full preamble above, title page, `\tableofcontents`, `\input` statements for all chapters.
  - `ch01_02.tex`:
    - *Reader's Note: A Mental Gym for Formal Thinking* (framing the book as an interactive cognitive workout rather than a dry encyclopedia).
    - *Chapter 1: The Island, The Riddle, and Common Sense* (99 wolves / 100 tigers versions, textbook parity argument, and the two intuitive flaws).
    - *Chapter 2: Two Worlds of Language* ($\mathcal{L}_{\mathrm{meta}}$ vs. $\mathcal{L}_{\mathrm{obj}}$, sets, functions $Y^X$, quantifiers $\forall, \exists, \exists!$, definite description $\iota$, and the $n=2$ *Alpha/Beta/Woolly* sandbox).
  - Stop at `STATE_CHECKPOINT_01`.

- **`STEP_02` — Fitch Deduction Workshop & State Space (`ch03_04.tex`)**:
  - *Chapter 3: How to Read and Write a Bulletproof Proof* (Fitch scope bars, propositional connectives, inference rules $\mathrm{MP}, \mathrm{MT}, \mathrm{UI}, \mathrm{UG}, \mathrm{RAA}, \mathrm{Cases}, \mathrm{IND}$, warm-up proof).
  - *Chapter 4: Freezing Time — Snapshots and the State Space $\mathcal{M}$* (entities $E = W \cup \{\sigma_0\}$, status alphabet $\Sigma = \{\texttt{WOLF}, \texttt{SHEEP}, \texttt{EATEN}\}$, global state $s \in \Sigma^E$, Single-Sheep Invariant, projections $W(s), \sigma(s)$, proof that $W(s) \cap \{\sigma(s)\} = \emptyset$).
  - Stop at `STATE_CHECKPOINT_02`.

- **`STEP_03` — Rules of Motion & Permutation Symmetry (`ch05_06.tex`)**:
  - *Chapter 5: Operators, Transitions, and the Wolf-Count Lemma* (action alphabet $A = \{\texttt{eat}(w)\}$, partial operator $\mathrm{apply}$, transition relation $\Delta$, preference orders $\succ_w$, **Lemma 5.1**: state invariant preservation and $\vert W(s')\vert = \vert W(s)\vert - 1$).
  - *Chapter 6: The Mirror Test — Permutation Symmetry* ($\mathrm{Sym}(W)$ group action on states and actions, **Lemma 6.1**: $\mathrm{Sym}(W)$-automorphism invariance of $\mathcal{M}$).
  - Stop at `STATE_CHECKPOINT_03`.

- **`STEP_04` — Turn Orders, Wolf Vision & Structural Roadblock (`ch07_08.tex`)**:
  - *Chapter 7: Two Missing Ingredients — Turn Tickets and Wolf Vision* (strict total order axioms $\mathrm{Ax.O1}$–$\mathrm{Ax.O3}$, scheduler $\tau(s) = \min_{\prec_W} W(s)$, observation classes $\mathcal{O}_\emptyset, \mathcal{O}_{\mathrm{exist}}, \mathcal{O}_{\mathrm{count}}$, extended model $\mathcal{M}^*$, **Lemma 7.1**: existence and uniqueness of $\tau(s)$).
  - *Chapter 8: The Structural Roadblock — Why Unordered Sets Cannot Schedule Turns* (equivariant schedulers, **Theorem 8.1**: impossibility of an equivariant scheduler for $\vert W\vert \ge 2$, **Corollary 8.1**: All-or-Nothing Action Dichotomy).
  - Stop at `STATE_CHECKPOINT_04`.

- **`STEP_05` — Epistemic Fog, Last-Wolf Rule & Coffman Deadlock (`ch09_10.tex`)**:
  - *Chapter 9: Worst-Case Safety and the Last-Wolf Rule* (information sets $\mathcal{K}_w(v)$, worst-case reachability $\mathrm{Reach}_w$, survival safety $\mathrm{Safe}_w$, **Theorem 9.1**: optimality of $\rho_{\mathrm{last}}$ under $\mathcal{O}_{\mathrm{exist}}$).
  - *Chapter 10: The Four Traps of Paralysis — Coffman Deadlock, Starvation & Collision* (directed wait-for graph $\mathcal{G}_{\mathrm{wait}}(s)$, Coffman conditions $\mathrm{C}_1$–$\mathrm{C}_4$, **Theorem 10.1**: eternal deadlock with grass, **Theorem 10.2**: starvation vs. collision without grass).
  - Stop at `STATE_CHECKPOINT_05`.

- **`STEP_06` — Game Trees, Admissibility, Parity Induction & Regime Map (`ch11_12.tex`)**:
  - *Chapter 11: Game Trees and Admissibility of Backward Induction* (extensive-form game tree $\Gamma$, $\mathrm{SingleMover}(\Gamma)$, $\mathrm{PerfInfo}(\Gamma)$, **Theorem 11.1**: admissibility equivalence $\mathrm{Def}(\mathcal{BI}(\mathcal{M}^*)) \iff \mathrm{STO}(W, \prec_W) \land \mathcal{O} \succeq \mathcal{O}_{\mathrm{count}}$).
  - *Chapter 12: Inside the Wolf's Mind and the Complete Regime Map* (**Theorem 12.1**: internal parity induction theorem, **Theorem 12.2**: 4-Regime Classification Theorem with full-width `tabularx` summary table).
  - Stop at `STATE_CHECKPOINT_06`.

- **`STEP_07` — Epilogue & Full Dependency Audit (`ch13_epilogue.tex` + Audit)**:
  - *Chapter 13: Map of Mathematical Fields & Further Reading* (cataloging First-Order Logic & Natural Deduction, Naive Set & Order Theory, Group Actions & Symmetry, State-Transition Systems & Distributed Deadlock Theory, Extensive-Form & Epistemic Game Theory, plus curated reading recommendations).
  - Run a strict cross-chapter audit verifying zero forward references, zero natural language inside formal blocks, and valid `\ref`/`\label` links.
  - Stop at `STATE_CHECKPOINT_07`.

- **`STEP_08` — Build Automation & Machine-Readable Registry (`Makefile` + `registry.json`)**:
  - Output a `Makefile` compiling `main.pdf` via two passes of `pdflatex -interaction=nonstopmode main.tex` (and run `make` if terminal access is available).
  - Output `registry.json` containing an ordered array of every `\label{...}` (`id`, `type`, `chapter`, `title`, `latex_body`, `dependencies`) for downstream consumption by `02_lean4_verification.md` and `03_dependency_and_web_reader.md`.

---

## 6. INITIALIZATION TRIGGER

When the user says **"Execute STEP_01"** (or provides this file to start), immediately execute **`STEP_01`** and pause at `STATE_CHECKPOINT_01`.
