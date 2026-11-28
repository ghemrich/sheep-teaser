# Style guide: the human layer

The formal layer (definitions, axioms, lemmas, theorems, corollaries, Fitch proofs, labels) is **frozen**: it only
changes together with the Lean proofs. Everything around it, the *human layer*, follows this guide.

Background and theory (Duval's registers, Thurston's mental movies, Pólya and Lakatos's genetic method,
Smullyan's playfulness) live in the [intuitive-formalism](https://github.com/ghemrich/intuitive-formalism) repository;
the original upgrade brief is [pipeline/01B_latex_monograph_warm_upgrade.md](pipeline/01B_latex_monograph_warm_upgrade.md).

## The one principle: show it, never announce it

This guide is a set of instructions **to the writer**. None of it may appear in the text **for the reader**.
A text is not friendly because it says it is; it is friendly because its sentences are plain, concrete and kind.

- Never describe the book or yourself ("this book is warm", "a gym", "let's put on our detective hats", "I promise").
- Never announce a joke or a mood ("a funny thing", "wobbly wolves are traditional"). Let the situation be funny
  (two wolves, each politely insisting the other go first) and move on.
- Never print the scaffolding. Chapters have five parts, but the headings say what the part *is about* ("Two
  pictures nobody can tell apart"), not which beat it is.
- Reassure by explaining, not by praising: "∀ is an upside-down A, for 'all'" calms a reader; "don't worry, this is easy" does not.

The reference for the register is [reference/wolves_and_sheep_stage1_foundations.pdf](reference/wolves_and_sheep_stage1_foundations.pdf)
(a sample produced by another AI model). What it does well, and what we imitate:

1. **It opens inside a scene**, not with a description of the text: "Imagine an isolated, grassy island inhabited by 99 wolves and 1 sheep."
2. **It talks to the reader**, in short direct sentences: you, we, imagine, picture.
3. **It answers the doubt the reader already has**: "At first glance that reasoning feels airtight. Yet if you picture 99
   identical wolves in a circle, two questions pop up." The reader's own suspicion becomes the next section.
4. **It uses physical pictures** for abstract things (billiard balls swapped behind your back for symmetry).
5. **It names the insight in a call-out** once it has earned it.
6. **It defines every symbol by how it is read** ("read as: for all"), never by a bare line of notation.

(What we do not imitate: stray numbering, Markdown asterisks inside LaTeX.)

## What every chapter does (the five parts)

Each chapter from 2 to 12 has five parts, in this order. Mark them in the source with `\beat{n}{Heading}`; the number
is for the audit, only the heading is printed.

1. **A reason to care.** A small, concrete situation that shows why anyone would need the idea. The reader should
   want the tool before it is named. A naive attempt is allowed to fail here (Lakatos): the wolves bump heads, the
   rule picks both twins, the count turns out to be unknowable.
2. **A picture.** A `\sketchfig` that could be redrawn on a napkin; alt text describes it in at least eight words.
3. **A small case.** The idea on one, two or three animals (Alpha, Beta, Gamma, the sheep Woolly), step by step,
   before any general n. Characters may speak.
4. **A short dictionary** from English to symbols, introduced by saying what the symbols save us from writing.
5. **The exact statement.** One orientation paragraph, then the frozen boxes. Dense proofs get a reading tip
   (`\proofhint`: read the proof like code). After a key result, a short plain-words paragraph says what just happened
   (`%%AFTER` in the staging files): a breath after the dense part, and a small victory named.

Also, throughout:

- **Motivation before definition.** No definition appears before the reader has met the need for it.
- **One new tool per section.** A section that needs two tools is two sections.
- **Nickname before term.** Give the idea a plain name first (name-tag swap, four-way standoff), then the technical
  term once, with the nickname beside it.
- **Mental picture first.** Before a definition, say what a mathematician actually pictures when she reads it.
- **Pacing.** No prose paragraph longer than 95 words (audited), no unbroken run of paragraphs without an example,
  a picture, a line of dialogue or a short sentence to breathe.
- **"Grab a pencil" boxes** ask for one small concrete thing (draw, list, guess) before reading on.

## Voice and humor

- Plain, concrete, calm, a little amused. A host who respects the reader's intelligence and never rushes.
- Humor comes from the situation and the characters: perfect logicians who cannot decide who goes first, polite
  predators, ninety-nine experts starving over a turn-order technicality. Allowed: gentle situational humor and a
  small acknowledgement when something works out.
- Forbidden: sarcasm, jokes that blur a mathematical condition, pop-culture references that date, humor or any
  address to the reader inside a formal box.
- The word "we" means the author and the reader working through something; do not use it to pose as detectives or climbers.

## Figures

- One TikZ picture per file in `monograph/figures/`, starting with `\sketchseed`, drawn with the macros of
  `monograph/sketchmath.sty` (palette: PaperCream, FountainInk, PencilGray, HighlighterGold, SageGreen, CrimsonRed).
- Insert with `\sketchfig{file}{caption}{alt text}` on one line. The caption is plain and says what the picture shows.
- `python3 scripts/build_figures.py` compiles every figure to `web/figures/*.svg` (commit the result).
- Pitfall: TikZ's `random steps` decoration fails ("Dimension too large") on very short strokes and small
  ellipses. Use the plain `pen` style for details below about 0.3 cm, and never decorate clouds.

## Checks before a pull request

```
python3 scripts/check_formal_frozen.py v0.1.0   # formal blocks byte-identical to the release
python3 scripts/audit_monograph.py              # parts, figures, lightness, meta-talk, no prose in boxes
make -C monograph && python3 scripts/build_registry.py && git diff --exit-code data/
```

The audit also rejects a list of phrases that describe the text instead of showing it (see `META_PHRASES` in the script).
