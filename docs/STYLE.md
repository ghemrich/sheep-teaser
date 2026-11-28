# Style guide: the human layer

The formal layer (definitions, axioms, lemmas, theorems, corollaries, Fitch proofs, labels) is **frozen**:
it only changes together with the Lean proofs. Everything around it, the *human layer*, follows this guide.
The theory behind it (Duval's registers, Thurston's mental movies, Pólya and Lakatos's genetic method,
Smullyan's playfulness) lives in the [intuitive-formalism](https://github.com/ghemrich/intuitive-formalism) repository;
the upgrade specification is [pipeline/01B_latex_monograph_warm_upgrade.md](pipeline/01B_latex_monograph_warm_upgrade.md).

## The five beats

Every chapter from 2 to 12 has exactly these `\beat` headings, in this order (enforced by
`scripts/audit_monograph.py` and the reader's smoke test):

| Beat | Heading | Content |
|---|---|---|
| 1 | The Human Hook | A relatable scene or frustration that shows *why* anyone would invent the tool |
| 2 | The Napkin Sketch | A `\sketchfig` the reader could redraw in fifteen seconds, with a descriptive alt text |
| 3 | The Toy Sandbox | The idea at n = 1, 2 or 3 with Alpha, Beta, Gamma and Woolly, before general n |
| 4 | The Friendly Translation | A conversational bridge and the English-to-symbol dictionary |
| 5 | The Formal Summit | A one-paragraph orientation, then the boxed items; `\proofhint` before dense proofs |

## Voice

- Curious, kind, conspiratorial: we are detectives examining a suspiciously neat magic trick together.
- Light humor about hyper-logical wolves, polite predators and 99 logicians starving over a technicality.
  Never sarcasm, never a joke that hides a mathematical condition, never a pop-culture reference that will date.
- **Anti-jargon:** give every technical term a plain nickname before the term (name-tag swap before
  *equivariant*, four-way traffic jam before *Coffman deadlock*).
- **Lightness:** no prose paragraph longer than 95 words (audited); break dense ideas with an example,
  a sketch or a "Grab a pencil" box.
- Inside formal boxes: no prose at all, and no humor. The summit is quiet.

## Figures

- One TikZ picture per file in `monograph/figures/`, starting with `\sketchseed`, drawn with the macros of
  `monograph/sketchmath.sty` (palette: PaperCream, FountainInk, PencilGray, HighlighterGold, SageGreen, CrimsonRed).
- Insert with `\sketchfig{file}{caption}{alt text}` on one line. The alt text describes the drawing in at least eight
  words; the web reader shows it as the image's alternative text.
- `python3 scripts/build_figures.py` compiles every figure to `web/figures/*.svg` (commit the result).
- Pitfall: TikZ's `random steps` decoration fails ("Dimension too large") on very short strokes and small
  ellipses. Use the plain `pen` style for details smaller than about 0.3 cm, and never decorate clouds.

## Checks before a pull request

```
python3 scripts/check_formal_frozen.py v0.1.0   # formal blocks byte-identical to the release
python3 scripts/audit_monograph.py              # beats, figures, lightness, no prose in boxes
make -C monograph && python3 scripts/build_registry.py && git diff --exit-code data/
```
