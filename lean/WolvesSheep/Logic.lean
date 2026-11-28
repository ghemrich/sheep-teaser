import Mathlib

/-!
# Language and proof rules (chapters 2 and 3)

The object-language notions of chapter 2 are Lean's own; the declarations below state the
LaTeX definitions in Lean and prove that they agree with the built-in notions.
-/

namespace WolvesSheep

/-- [LaTeX: def:function_space] `Y^X` is the type of functions `X → Y`. -/
abbrev FunSpace (X Y : Type*) := X → Y

/-- [LaTeX: def:unique_exists] `∃! x, φ x ↔ ∃ x, φ x ∧ ∀ y, φ y → y = x`. -/
theorem unique_exists_iff {α : Sort*} (p : α → Prop) :
    (∃! x, p x) ↔ ∃ x, p x ∧ ∀ y, p y → y = x :=
  Iff.rfl

/-- [LaTeX: def:definite_description] `ι x, φ x`, the unique object with a property. -/
noncomputable def iota {α : Sort*} (p : α → Prop) (h : ∃! x, p x) : α :=
  Classical.choose h.exists

/-- [LaTeX: def:definite_description] `(∃! x, φ x) → φ (ι x, φ x)`. -/
theorem iota_spec {α : Sort*} (p : α → Prop) (h : ∃! x, p x) : p (iota p h) :=
  Classical.choose_spec h.exists

/-- [LaTeX: def:iverson] The Iverson bracket `[φ]`. -/
def iverson (p : Prop) [Decidable p] : ℕ := if p then 1 else 0

theorem iverson_eq_one_iff (p : Prop) [Decidable p] : iverson p = 1 ↔ p := by
  unfold iverson; split_ifs with h <;> simp [h]

/-- [LaTeX: def:cardinality] `|X| = k` iff there is a bijection between `X` and `{1, …, k}`. -/
theorem card_eq_iff_equiv (X : Type*) [Fintype X] (k : ℕ) :
    Fintype.card X = k ↔ Nonempty (X ≃ Fin k) := by
  simpa using Fintype.card_eq (α := X) (β := Fin k)

/-- [LaTeX: def:inference_rules] The rules of the Fitch calculus hold in Lean's logic. -/
theorem inference_rules :
    (∀ φ ψ : Prop, φ → ψ → φ ∧ ψ) ∧                       -- ∧I
    (∀ φ ψ : Prop, φ ∧ ψ → φ) ∧ (∀ φ ψ : Prop, φ ∧ ψ → ψ) ∧  -- ∧E
    (∀ φ ψ : Prop, φ → φ ∨ ψ) ∧                             -- ∨I
    (∀ φ ψ : Prop, (φ → ψ) → (φ → ψ)) ∧                     -- CP
    (∀ φ ψ : Prop, φ → (φ → ψ) → ψ) ∧                       -- MP
    (∀ φ ψ : Prop, ¬ψ → (φ → ψ) → ¬φ) ∧                     -- MT
    (∀ (α : Type) (p : α → Prop) (t : α), (∀ x, p x) → p t) ∧   -- UI
    (∀ (α : Type) (p : α → Prop), (∀ a, p a) → ∀ x, p x) ∧      -- UG
    (∀ (α : Type) (p : α → Prop) (t : α), p t → ∃ x, p x) ∧     -- EI
    (∀ (α : Type) (p : α → Prop) (χ : Prop), (∃ x, p x) → (∀ a, p a → χ) → χ) ∧  -- EE
    (∀ φ : Prop, (¬φ → False) → φ) ∧                         -- RAA
    (∀ φ ψ χ : Prop, φ ∨ ψ → (φ → χ) → (ψ → χ) → χ) ∧       -- Cases
    (∀ p : ℕ → Prop, p 0 → (∀ k, p k → p (k + 1)) → ∀ k, p k) ∧  -- IND
    (∀ (α : Type) (p : α → Prop) (a b : α), a = b → p a → p b) :=  -- Subst
  ⟨fun _ _ h1 h2 => ⟨h1, h2⟩, fun _ _ h => h.1, fun _ _ h => h.2, fun _ _ h => Or.inl h,
    fun _ _ h => h, fun _ _ h1 h2 => h2 h1, fun _ _ hn h hp => hn (h hp),
    fun _ _ _ h => h _, fun _ _ h => h, fun _ _ t h => ⟨t, h⟩, fun _ _ _ h1 h2 =>
      h1.elim fun a ha => h2 a ha,
    fun _ h => Classical.byContradiction h, fun _ _ _ h h1 h2 => h.elim h1 h2,
    fun _ h0 hs k => Nat.rec h0 hs k, fun _ _ _ _ h hp => h ▸ hp⟩

/-- [LaTeX: lem:hyp_syllogism] Hypothetical syllogism. -/
theorem hyp_syllogism (P Q R : Prop) : (P → Q) ∧ (Q → R) → P → R :=
  fun h p => h.2 (h.1 p)

end WolvesSheep
