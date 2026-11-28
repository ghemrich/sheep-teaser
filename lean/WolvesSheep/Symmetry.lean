import WolvesSheep.Basic

/-!
# Permutation symmetry (chapter 6)
-/

set_option linter.unusedSectionVars false

namespace WolvesSheep

variable {W : Type*} [Fintype W] [DecidableEq W]

/-- [LaTeX: def:sym_action] `π̂`, the extension of `π ∈ Sym(W)` to entities fixing `σ₀`. -/
def hatPerm (π : Equiv.Perm W) : Equiv.Perm (Entity W) :=
  Equiv.sumCongr π (Equiv.refl Unit)

@[simp] theorem hatPerm_inl (π : Equiv.Perm W) (w : W) :
    hatPerm π (Sum.inl w) = Sum.inl (π w) := rfl

@[simp] theorem hatPerm_inr (π : Equiv.Perm W) :
    hatPerm π (Sum.inr ()) = Sum.inr () := rfl

@[simp] theorem hatPerm_symm_inl (π : Equiv.Perm W) (w : W) :
    (hatPerm π).symm (Sum.inl w) = Sum.inl (π.symm w) := rfl

@[simp] theorem hatPerm_symm_inr (π : Equiv.Perm W) :
    (hatPerm π).symm (Sum.inr ()) = Sum.inr () := rfl

/-- [LaTeX: def:sym_action] The action `(π · s)(e) = s(π̂⁻¹ e)` of `Sym(W)` on states. -/
def permuteState (π : Equiv.Perm W) (s : State W) : State W where
  val := fun e => s.val ((hatPerm π).symm e)
  sheep₀_ne_wolf := by simpa using s.sheep₀_ne_wolf
  unique_sheep := by
    obtain ⟨e, he, huniq⟩ := s.unique_sheep
    refine ⟨hatPerm π e, by simpa using he, fun e' he' => ?_⟩
    have := huniq ((hatPerm π).symm e') he'
    rw [← this]
    simp

/-- [LaTeX: def:sym_action] The action `π · eat(w) = eat(π w)` on actions. -/
def permuteAction (π : Equiv.Perm W) : Action W → Action W
  | .eat w => .eat (π w)

@[simp] theorem permuteState_val (π : Equiv.Perm W) (s : State W) (e : Entity W) :
    (permuteState π s).val e = s.val ((hatPerm π).symm e) := rfl

/-- `W(π · s) = π[W(s)]`. -/
theorem activeWolves_permute (π : Equiv.Perm W) (s : State W) :
    activeWolves (permuteState π s) = (activeWolves s).image π := by
  ext u
  simp only [mem_activeWolves, permuteState_val, hatPerm_symm_inl, Finset.mem_image]
  constructor
  · intro h
    exact ⟨π.symm u, h, by simp⟩
  · rintro ⟨a, ha, rfl⟩
    simpa using ha

/-- `σ(π · s) = π̂(σ(s))`. -/
theorem currentSheep_permute (π : Equiv.Perm W) (s : State W) :
    currentSheep (permuteState π s) = hatPerm π (currentSheep s) :=
  (eq_currentSheep (by simpa using val_currentSheep s)).symm

/-- `π · s₀ = s₀`. -/
theorem permuteState_init (π : Equiv.Perm W) :
    permuteState π (initState W) = initState W := by
  apply State.ext
  funext e
  rcases e with w | u
  · simp [initState]
  · cases u
    simp [initState]

theorem permuteState_one (s : State W) : permuteState 1 s = s := by
  apply State.ext
  funext e
  rcases e with w | ⟨⟩
  · rfl
  · rfl

theorem permuteAction_mem (π : Equiv.Perm W) (s : State W) {w : W} (hw : w ∈ activeWolves s) :
    π w ∈ activeWolves (permuteState π s) := by
  rw [activeWolves_permute]
  exact Finset.mem_image_of_mem π hw

/-- Eating commutes with the action of `π`. -/
theorem permute_applyEat (π : Equiv.Perm W) (s : State W) (w : W) (hw : w ∈ activeWolves s) :
    permuteState π (applyEat s w hw) =
      applyEat (permuteState π s) (π w) (permuteAction_mem π s hw) := by
  apply State.ext
  funext e
  have h1 : (hatPerm π).symm e = currentSheep s ↔ e = hatPerm π (currentSheep s) :=
    Equiv.symm_apply_eq _
  have h2 : (hatPerm π).symm e = Sum.inl w ↔ e = Sum.inl (π w) := by
    rw [Equiv.symm_apply_eq]; simp
  simp only [permuteState_val, applyEat, currentSheep_permute, h1, h2]

/-- [LaTeX: def:transposition] The transposition `(a b)` is `Equiv.swap a b`. -/
theorem transposition_perm (a b : W) :
    Equiv.swap a b * Equiv.swap a b = 1 ∧ Equiv.swap a b a = b :=
  ⟨Equiv.swap_mul_self a b, Equiv.swap_apply_left a b⟩

/-- [LaTeX: lem:transposition_perm] A transposition is a permutation sending `a` to `b`. -/
theorem transposition_is_perm (a b : W) :
    ∃ π : Equiv.Perm W, π = Equiv.swap a b ∧ π a = b :=
  ⟨Equiv.swap a b, rfl, Equiv.swap_apply_left a b⟩

/-- [LaTeX: lem:automorphism_invariance] Automorphism invariance of the model. -/
theorem automorphism_invariance (π : Equiv.Perm W) :
    (∀ s : State W, activeWolves (permuteState π s) = (activeWolves s).image π ∧
        currentSheep (permuteState π s) = hatPerm π (currentSheep s)) ∧
    permuteState π (initState W) = initState W ∧
    ∀ (s : State W) (w : W) (hw : w ∈ activeWolves s),
      ∃ h : π w ∈ activeWolves (permuteState π s),
        applyEat (permuteState π s) (π w) h = permuteState π (applyEat s w hw) :=
  ⟨fun s => ⟨activeWolves_permute π s, currentSheep_permute π s⟩,
    permuteState_init π,
    fun s w hw => ⟨permuteAction_mem π s hw, (permute_applyEat π s w hw).symm⟩⟩

end WolvesSheep
