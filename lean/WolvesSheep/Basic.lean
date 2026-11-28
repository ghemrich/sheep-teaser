import Mathlib

/-!
# State space and transitions (chapters 4 and 5)

Every declaration carries a doc-comment tag `[LaTeX: <label>]` naming the item of
`data/registry.json` it formalizes.

Modelling notes:
* `Entity W = W ⊕ Unit`; `Sum.inr ()` is the original sheep `σ₀`.
* The invariants of `def:state_space` are fields of the structure `State`, so
  `s ∈ 𝒮` holds by construction and Lean checks that every operator preserves it.
-/

set_option linter.unusedSectionVars false

namespace WolvesSheep

/-- [LaTeX: def:status_alphabet] The status alphabet `Σ = {WOLF, SHEEP, EATEN}`. -/
inductive Status
  | wolf
  | sheep
  | eaten
  deriving DecidableEq, Repr

instance : Fintype Status :=
  ⟨{Status.wolf, Status.sheep, Status.eaten}, fun x => by cases x <;> simp⟩

/-- [LaTeX: def:entity_set] The entities `E = W ∪ {σ₀}`; `Sum.inr ()` is `σ₀`. -/
abbrev Entity (W : Type*) := W ⊕ Unit

/-- [LaTeX: def:state_space] Global states: `s(σ₀) ≠ WOLF` and exactly one animal is the sheep. -/
@[ext]
structure State (W : Type*) where
  val : Entity W → Status
  sheep₀_ne_wolf : val (Sum.inr ()) ≠ Status.wolf
  unique_sheep : ∃! e, val e = Status.sheep

variable {W : Type*} [Fintype W] [DecidableEq W]

/-- [LaTeX: def:projections] `W(s)`, the animals of `W` that are still wolves. -/
def activeWolves (s : State W) : Finset W :=
  Finset.univ.filter fun w => s.val (Sum.inl w) = Status.wolf

/-- [LaTeX: def:projections] `σ(s)`, the current sheep (definite description `ι`). -/
noncomputable def currentSheep (s : State W) : Entity W :=
  Classical.choose s.unique_sheep

theorem mem_activeWolves {s : State W} {w : W} :
    w ∈ activeWolves s ↔ s.val (Sum.inl w) = Status.wolf := by
  simp [activeWolves]

theorem val_currentSheep (s : State W) : s.val (currentSheep s) = Status.sheep :=
  (Classical.choose_spec s.unique_sheep).1

theorem eq_currentSheep {s : State W} {e : Entity W} (h : s.val e = Status.sheep) :
    e = currentSheep s :=
  (Classical.choose_spec s.unique_sheep).2 e h

/-- [LaTeX: lem:sheep_not_wolf] The current sheep is not one of the wolves. -/
theorem sheep_not_wolf (s : State W) {w : W} (hw : w ∈ activeWolves s) :
    (Sum.inl w : Entity W) ≠ currentSheep s := by
  intro h
  have h1 := val_currentSheep s
  rw [← h, mem_activeWolves.1 hw] at h1
  exact Status.noConfusion h1

/-- [LaTeX: def:initial_state] All wolves are wolves, the original sheep is the sheep. -/
def initState (W : Type*) : State W where
  val := Sum.elim (fun _ => Status.wolf) (fun _ => Status.sheep)
  sheep₀_ne_wolf := by simp
  unique_sheep := by
    refine ⟨Sum.inr (), by simp, ?_⟩
    rintro (w | u) hw
    · simp at hw
    · rfl

/-- [LaTeX: lem:initial_valid] The initial state: `W(s₀) = W` and `σ(s₀) = σ₀`
(validity `s₀ ∈ 𝒮` holds by construction of `State`). -/
theorem initial_valid :
    activeWolves (initState W) = Finset.univ ∧ currentSheep (initState W) = Sum.inr () := by
  refine ⟨?_, ?_⟩
  · ext w; simp [mem_activeWolves, initState]
  · exact (eq_currentSheep (by simp [initState])).symm

/-- [LaTeX: def:action_alphabet] The only action is a wolf eating the sheep. -/
inductive Action (W : Type*)
  | eat : W → Action W

/-- [LaTeX: def:preference] `SHEEP ≻ WOLF ≻ EATEN`. -/
def Prefers : Status → Status → Prop
  | .sheep, .wolf => True
  | .wolf, .eaten => True
  | .sheep, .eaten => True
  | _, _ => False

/-- [LaTeX: def:apply] The result of the meal by wolf `w`: the sheep becomes `EATEN`, the eater
becomes `SHEEP`. Definedness (`w ∈ W(s)`) is the hypothesis `hw`. -/
noncomputable def applyEat (s : State W) (w : W) (hw : w ∈ activeWolves s) : State W where
  val := fun e =>
    if e = currentSheep s then Status.eaten
    else if e = Sum.inl w then Status.sheep
    else s.val e
  sheep₀_ne_wolf := by
    have hne : (Sum.inl w : Entity W) ≠ Sum.inr () := Sum.inl_ne_inr
    by_cases h1 : (Sum.inr () : Entity W) = currentSheep s
    · simp [h1]
    · by_cases h2 : (Sum.inr () : Entity W) = Sum.inl w
      · exact absurd h2.symm hne
      · simp only [h1, h2, ite_false]
        exact s.sheep₀_ne_wolf
  unique_sheep := by
    have hw' := sheep_not_wolf s hw
    refine ⟨Sum.inl w, ?_, ?_⟩
    · simp [hw']
    · intro e he
      by_cases h1 : e = currentSheep s
      · simp [h1] at he
      · by_cases h2 : e = Sum.inl w
        · exact h2
        · simp only [h1, h2, ite_false] at he
          exact absurd (eq_currentSheep he) h1

/-- [LaTeX: def:apply] The partial operator `apply(s, eat(w))`, `none` when undefined. -/
noncomputable def apply (s : State W) : Action W → Option (State W)
  | .eat w => if hw : w ∈ activeWolves s then some (applyEat s w hw) else none

/-- [LaTeX: def:transition] The transition relation `Δ`. -/
def Delta (s : State W) (a : Action W) (s' : State W) : Prop :=
  apply s a = some s'

@[simp] theorem applyEat_val_sheep (s : State W) (w : W) (hw : w ∈ activeWolves s) :
    (applyEat s w hw).val (currentSheep s) = Status.eaten := by
  simp [applyEat]

@[simp] theorem applyEat_val_self (s : State W) (w : W) (hw : w ∈ activeWolves s) :
    (applyEat s w hw).val (Sum.inl w) = Status.sheep := by
  simp [applyEat, sheep_not_wolf s hw]

theorem applyEat_val_other (s : State W) (w : W) (hw : w ∈ activeWolves s) {e : Entity W}
    (h1 : e ≠ currentSheep s) (h2 : e ≠ Sum.inl w) :
    (applyEat s w hw).val e = s.val e := by
  simp [applyEat, h1, h2]

/-- [LaTeX: lem:wolf_count_decrement] One meal: the eater is the sheep, exactly one wolf is gone.
Validity of the new state (`s' ∈ 𝒮`) is part of the construction of `applyEat`. -/
theorem wolf_count_decrement (s : State W) (w : W) (hw : w ∈ activeWolves s) :
    currentSheep (applyEat s w hw) = Sum.inl w ∧
    activeWolves (applyEat s w hw) = (activeWolves s).erase w ∧
    (activeWolves (applyEat s w hw)).card = (activeWolves s).card - 1 := by
  have hsheep : currentSheep (applyEat s w hw) = Sum.inl w :=
    (eq_currentSheep (by simp)).symm
  have hset : activeWolves (applyEat s w hw) = (activeWolves s).erase w := by
    ext u
    simp only [mem_activeWolves, Finset.mem_erase]
    by_cases hu : u = w
    · subst hu; simp
    · by_cases h1 : (Sum.inl u : Entity W) = currentSheep s
      ·
        simp [applyEat, h1, hu, val_currentSheep]
      · rw [applyEat_val_other s w hw h1 (by simpa using hu)]
        simp [hu]
  exact ⟨hsheep, hset, by rw [hset]; exact Finset.card_erase_of_mem hw⟩

end WolvesSheep
