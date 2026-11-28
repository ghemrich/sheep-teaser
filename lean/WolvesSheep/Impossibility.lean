import WolvesSheep.Symmetry

/-!
# Turn orders, observation classes and the structural roadblock (chapters 7 and 8)

The order axioms are *fields of a structure* (`STO`), not Lean `axiom`s: every theorem that needs
an order takes an explicit hypothesis `h : STO lt`.
-/

set_option linter.unusedSectionVars false

namespace WolvesSheep

variable {W : Type*} [Fintype W] [DecidableEq W]

/-- [LaTeX: def:sto] A strict total order `STO(W, ≺)`: the three order axioms. -/
structure STO (lt : W → W → Prop) : Prop where
  /-- [LaTeX: ax:o1] Irreflexivity. -/
  irrefl : ∀ w, ¬ lt w w
  /-- [LaTeX: ax:o2] Transitivity. -/
  trans : ∀ u v w, lt u v → lt v w → lt u w
  /-- [LaTeX: ax:o3] Totality. -/
  total : ∀ u v, u ≠ v → lt u v ∨ lt v u

/-- Existence half of Lemma 7.1, by induction on the finite set. -/
theorem min_exists {lt : W → W → Prop} (h : STO lt) :
    ∀ X : Finset W, X.Nonempty → ∃ x, x ∈ X ∧ ∀ y ∈ X, y ≠ x → lt x y := by
  intro X
  induction X using Finset.induction_on with
  | empty => intro hX; exact absurd hX (by simp)
  | insert a s ha ih =>
    intro _
    by_cases hs : s.Nonempty
    · obtain ⟨m, hm, hmin⟩ := ih hs
      have ham : a ≠ m := fun e => ha (e ▸ hm)
      rcases h.total a m ham with h1 | h1
      · refine ⟨a, Finset.mem_insert_self a s, fun y hy hya => ?_⟩
        rcases Finset.mem_insert.1 hy with rfl | hy'
        · exact absurd rfl hya
        · by_cases hym : y = m
          · subst hym; exact h1
          · exact h.trans _ _ _ h1 (hmin y hy' hym)
      · refine ⟨m, Finset.mem_insert_of_mem hm, fun y hy hym => ?_⟩
        rcases Finset.mem_insert.1 hy with rfl | hy'
        · exact h1
        · exact hmin y hy' hym
    · have hse : s = ∅ := Finset.not_nonempty_iff_eq_empty.1 hs
      subst hse
      refine ⟨a, by simp, fun y hy hya => ?_⟩
      simp at hy
      exact absurd hy hya

/-- [LaTeX: lem:scheduler_exists_unique] Every non-empty set of wolves has exactly one `≺`-minimum. -/
theorem scheduler_exists_unique {lt : W → W → Prop} (h : STO lt) (X : Finset W)
    (hX : X.Nonempty) : ∃! x, x ∈ X ∧ ∀ y ∈ X, y ≠ x → lt x y := by
  obtain ⟨x, hx, hmin⟩ := min_exists h X hX
  refine ⟨x, ⟨hx, hmin⟩, ?_⟩
  rintro x' ⟨hx', hmin'⟩
  by_contra hne
  exact h.irrefl x (h.trans _ _ _ (hmin x' hx' hne) (hmin' x hx (Ne.symm hne)))

/-- [LaTeX: def:scheduler] `τ(s) = min_≺ W(s)` on states that still have wolves. -/
noncomputable def scheduler {lt : W → W → Prop} (h : STO lt) (s : State W)
    (hs : (activeWolves s).Nonempty) : W :=
  Classical.choose (scheduler_exists_unique h _ hs).exists

theorem scheduler_spec {lt : W → W → Prop} (h : STO lt) (s : State W)
    (hs : (activeWolves s).Nonempty) :
    scheduler h s hs ∈ activeWolves s ∧
      ∀ y ∈ activeWolves s, y ≠ scheduler h s hs → lt (scheduler h s hs) y :=
  Classical.choose_spec (scheduler_exists_unique h _ hs).exists

/-- [LaTeX: def:observation_classes] The three observation classes
`𝒪_∅`, `𝒪_exist`, `𝒪_count`. -/
inductive ObsKind
  | empty
  | exist
  | count
  deriving DecidableEq

/-- [LaTeX: def:observation_classes] The value set `V` of an observation class. -/
abbrev ObsKind.V : ObsKind → Type
  | .empty => Unit
  | .exist => Bool
  | .count => ℕ

/-- [LaTeX: def:observation_classes] `view_w(s)`. -/
def viewOf : (k : ObsKind) → W → State W → k.V
  | .empty, _, _ => ()
  | .exist, w, s => decide ((activeWolves s \ {w}).Nonempty)
  | .count, _, s => (activeWolves s).card

/-- [LaTeX: def:observation_classes] The count function `g_𝒪` of an observation class. -/
def ObsKind.g : (k : ObsKind) → ℕ → k.V
  | .empty, _ => ()
  | .exist, n => decide (2 ≤ n)
  | .count, n => n

/-- [LaTeX: def:extended_model] `ℳ* = (ℳ, ord, 𝒪)`; `ord = none` is `⊥`. -/
structure ExtModel (W : Type*) where
  ord : Option (W → W → Prop)
  ord_sto : ∀ lt, ord = some lt → STO lt
  obs : ObsKind

/-- [LaTeX: lem:views_count] What a wolf sees is a function of the wolf count. -/
theorem views_count (k : ObsKind) (s : State W) {w : W} (hw : w ∈ activeWolves s) :
    viewOf k w s = k.g (activeWolves s).card := by
  cases k
  · rfl
  · simp only [viewOf, ObsKind.g, decide_eq_decide]
    rw [Finset.sdiff_singleton_eq_erase, ← Finset.card_pos, Finset.card_erase_of_mem hw]
    have := Finset.card_pos.2 ⟨w, hw⟩
    omega
  · rfl

/-- [LaTeX: def:equivariant_scheduler] A turn rule that commutes with every reshuffling,
`Equiv(τ)`; `τ` is only constrained on `𝒮⁺`, the states that still have wolves. -/
def IsEquivariant (τ : State W → W) : Prop :=
  ∀ (π : Equiv.Perm W) (s : State W), (activeWolves s).Nonempty →
    τ (permuteState π s) = π (τ s)

/-- [LaTeX: thm:no_equivariant_scheduler] With two or more wolves no scheduler is equivariant. -/
theorem no_equivariant_scheduler (hcard : 2 ≤ Fintype.card W) :
    ¬ ∃ τ : State W → W, IsEquivariant τ := by
  rintro ⟨τ, hτ⟩
  have : Nonempty W := Fintype.card_pos_iff.1 (by omega)
  have hne : (activeWolves (initState W)).Nonempty := by
    rw [initial_valid.1]; exact Finset.univ_nonempty
  obtain ⟨w', hw'⟩ := Fintype.exists_ne_of_one_lt_card (by omega) (τ (initState W))
  have key := hτ (Equiv.swap (τ (initState W)) w') (initState W) hne
  rw [permuteState_init, Equiv.swap_apply_left] at key
  exact hw' key.symm

/-- [LaTeX: def:anonymous_policy] A decision. -/
inductive Decision
  | eat
  | wait
  deriving DecidableEq

/-- [LaTeX: def:anonymous_policy] `D_eat(s)`: the wolves whose shared rule `ρ` says eat. -/
def eaters (k : ObsKind) (ρ : k.V → Decision) (s : State W) : Finset W :=
  (activeWolves s).filter fun w => ρ (viewOf k w s) = Decision.eat

/-- [LaTeX: cor:all_or_nothing] Under a shared rule either nobody or every living wolf eats. -/
theorem all_or_nothing (k : ObsKind) (ρ : k.V → Decision) :
    (∀ s : State W, eaters k ρ s = ∅ ∨ eaters k ρ s = activeWolves s) ∧
    (2 ≤ Fintype.card W →
      eaters k ρ (initState W) = ∅ ∨ 2 ≤ (eaters k ρ (initState W)).card) ∧
    (2 ≤ Fintype.card W →
      ¬ ∃ τ : State W → W, IsEquivariant τ ∧
        ∀ s, (eaters k ρ s).Nonempty → τ s ∈ eaters k ρ s) := by
  have first : ∀ s : State W, eaters k ρ s = ∅ ∨ eaters k ρ s = activeWolves s := by
    intro s
    by_cases hne : (eaters k ρ s).Nonempty
    · right
      obtain ⟨w, hw⟩ := hne
      have hw' := Finset.mem_filter.1 hw
      apply Finset.Subset.antisymm (Finset.filter_subset _ _)
      intro u hu
      refine Finset.mem_filter.2 ⟨hu, ?_⟩
      rw [views_count k s hu, ← views_count k s hw'.1]
      exact hw'.2
    · left; exact Finset.not_nonempty_iff_eq_empty.1 hne
  refine ⟨first, fun hcard => ?_, fun hcard ⟨τ, hτ, _⟩ => no_equivariant_scheduler hcard ⟨τ, hτ⟩⟩
  rcases first (initState W) with h | h
  · exact Or.inl h
  · right
    rw [h, initial_valid.1, Finset.card_univ]
    exact hcard

end WolvesSheep
