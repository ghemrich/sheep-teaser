import WolvesSheep.Deadlock

/-!
# Backward-induction admissibility, parity and the regime map (chapters 11 and 12)

Modelling notes:
* A turn rule `τ : State W → W` is total; the LaTeX condition `τ ∈ W^{𝒮⁺}` only constrains it on
  states that still have wolves, which is exactly how `Sel`, `IsEquivariant` and
  `IsEquivariantUnder` are stated.
* The mutual recursion `Φ`/`dec` of Definition 12.1 is realized by `phiEat` (which unfolds `dec`
  one level); `phiEat_succ` is the equation of the LaTeX text.
-/

set_option linter.unusedSectionVars false

universe u

namespace WolvesSheep

/-! ## Chapter 11 -/

/-- [LaTeX: def:game_tree] A finite game `Γ = (D, μ, ℐ)`: positions, partial mover function and
a partition into information sets (a setoid). -/
structure GameTree (W : Type u) where
  D : Type u
  finite : Finite D
  μ : D → Option W
  info : Setoid D

/-- [LaTeX: def:game_tree] Every position has a mover. -/
def GameTree.SingleMover {W : Type u} (Γ : GameTree W) : Prop :=
  ∀ h, (Γ.μ h).isSome

/-- [LaTeX: def:game_tree] Every information set is a single position. -/
def GameTree.PerfInfo {W : Type u} (Γ : GameTree W) : Prop :=
  ∀ a b : Γ.D, Γ.info a b → a = b

/-- [LaTeX: def:game_tree] `Def(ℬ𝒥(Γ))`: backward induction is defined. -/
def GameTree.DefBI {W : Type u} (Γ : GameTree W) : Prop :=
  Γ.SingleMover ∧ Γ.PerfInfo

variable {W : Type u} [Fintype W] [DecidableEq W]

instance : Finite (State W) :=
  Finite.of_injective State.val (fun _ _ h => State.ext h)

/-- [LaTeX: def:selector_path] `Sel(τ)`: `τ` names a living wolf in every state with wolves. -/
def Sel (τ : State W → W) : Prop :=
  ∀ s, (activeWolves s).Nonempty → τ s ∈ activeWolves s

/-- [LaTeX: def:selector_path] The played path `s^τ_j`. -/
noncomputable def pathState (τ : State W → W) : ℕ → State W
  | 0 => initState W
  | j + 1 =>
    if h : τ (pathState τ j) ∈ activeWolves (pathState τ j) then
      applyEat (pathState τ j) (τ (pathState τ j)) h
    else pathState τ j

/-- [LaTeX: def:selector_path] `Path_τ`. -/
def Path (τ : State W → W) : Set (State W) :=
  {s | ∃ j ≤ Fintype.card W, pathState τ j = s}

/-- [LaTeX: def:aut_model] `Aut(ℳ*)`: all reshufflings without a queue, order-preserving ones
with a queue. -/
def Aut : Option (W → W → Prop) → Set (Equiv.Perm W)
  | none => Set.univ
  | some lt => {π | ∀ u v, lt u v ↔ lt (π u) (π v)}

/-- [LaTeX: def:aut_model] `Equiv_G(τ)`. -/
def IsEquivariantUnder (G : Set (Equiv.Perm W)) (τ : State W → W) : Prop :=
  ∀ π ∈ G, ∀ s, (activeWolves s).Nonempty → τ (permuteState π s) = π (τ s)

/-- [LaTeX: def:model_game] The decision nodes `D_τ = Path_τ ∩ 𝒮⁺`. -/
def DSet (τ : State W → W) : Set (State W) :=
  Path τ ∩ {s | (activeWolves s).Nonempty}

/-- [LaTeX: def:model_game] The game `Γ(ℳ*, τ)`: mover `τ(s)`; two positions are in one
information set when the mover sees the same value. -/
def modelGame (M : ExtModel W) (τ : State W → W) : GameTree W where
  D := ↥(DSet τ)
  finite := inferInstance
  μ := fun s => some (τ s.1)
  info := Setoid.ker (fun s : ↥(DSet τ) => viewOf M.obs (τ s.1) s.1)

/-- [LaTeX: def:bi_admissible] `Def(ℬ𝒥(ℳ*))`. -/
def DefBI (M : ExtModel W) : Prop :=
  ∃ τ : State W → W, Sel τ ∧ IsEquivariantUnder (Aut M.ord) τ ∧ (modelGame M τ).DefBI

/-- [LaTeX: def:count_resolving] `𝒪 ⪰ 𝒪_count`: different head-counts give different values. -/
def CountResolving (W : Type u) [Fintype W] (k : ObsKind) : Prop :=
  ∀ a b : ℕ, 1 ≤ a → a ≤ Fintype.card W → 1 ≤ b → b ≤ Fintype.card W → k.g a = k.g b → a = b

/-- A permutation that preserves a strict order and shifts an element up is impossible. -/
theorem no_shift {lt : W → W → Prop} (hirr : ∀ w, ¬ lt w w)
    (htrans : ∀ u v w, lt u v → lt v w → lt u w) (π : Equiv.Perm W)
    (hπ : ∀ u v, lt u v ↔ lt (π u) (π v)) (u : W) (h : lt u (π u)) : False := by
  have h1 : ∀ n : ℕ, lt ((π ^ n) u) ((π ^ (n + 1)) u) := by
    intro n
    induction n with
    | zero => simpa using h
    | succ n ih =>
      have := (hπ _ _).1 ih
      simpa [pow_succ', Equiv.Perm.mul_apply] using this
  have h2 : ∀ n : ℕ, lt u ((π ^ (n + 1)) u) := by
    intro n
    induction n with
    | zero => simpa using h
    | succ n ih => exact htrans _ _ _ ih (h1 (n + 1))
  have hpos : 0 < orderOf π := orderOf_pos π
  have := h2 (orderOf π - 1)
  rw [Nat.sub_add_cancel hpos, pow_orderOf_eq_one] at this
  exact hirr u (by simpa using this)

/-- [LaTeX: lem:aut_trivial] Without a queue every reshuffling is a symmetry; with a queue only
the identity is. -/
theorem aut_trivial :
    (Aut (W := W) none = Set.univ) ∧
    ∀ lt : W → W → Prop, STO lt → Aut (some lt) = {1} := by
  refine ⟨rfl, fun lt hlt => ?_⟩
  ext π
  simp only [Aut, Set.mem_ofPred_eq, Set.mem_singleton_iff]
  constructor
  · intro hπ
    by_contra hne
    obtain ⟨u, hu⟩ : ∃ u, π u ≠ u := by
      by_contra hall
      push Not at hall
      exact hne (Equiv.ext hall)
    rcases hlt.total u (π u) (Ne.symm hu) with h | h
    · exact no_shift hlt.irrefl hlt.trans π hπ u h
    · exact no_shift (lt := fun a b => lt b a) hlt.irrefl
        (fun a b c h1 h2 => hlt.trans c b a h2 h1) π (fun a b => hπ b a) u h
  · rintro rfl u v
    simp

/-- [LaTeX: lem:path_counts] Along the played path the wolf count falls by one per step, so a
state on the path is determined by its wolf count. -/
theorem path_counts {τ : State W → W} (hτ : Sel τ) :
    (∀ j ≤ Fintype.card W,
      (activeWolves (pathState τ j)).card = Fintype.card W - j) ∧
    ∀ s ∈ Path τ, ∀ s' ∈ Path τ,
      (activeWolves s).card = (activeWolves s').card → s = s' := by
  have hcount : ∀ j ≤ Fintype.card W,
      (activeWolves (pathState τ j)).card = Fintype.card W - j := by
    intro j
    induction j with
    | zero =>
      intro _
      simp [pathState, initial_valid.1]
    | succ j ih =>
      intro hj
      have hc := ih (by omega)
      have hne : (activeWolves (pathState τ j)).Nonempty :=
        Finset.card_pos.1 (by omega)
      have hmem := hτ _ hne
      have := (wolf_count_decrement _ _ hmem).2.2
      simp only [pathState, dite_eq_left hmem]
      omega
  refine ⟨hcount, ?_⟩
  rintro _ ⟨j, hj, rfl⟩ _ ⟨j', hj', rfl⟩ hcard
  rw [hcount j hj, hcount j' hj'] at hcard
  have : j = j' := by omega
  rw [this]

/-- A total scheduler from a strict total order (an arbitrary wolf where no wolf is left). -/
noncomputable def schedTotal [Nonempty W] {lt : W → W → Prop} (h : STO lt) :
    State W → W :=
  fun s => if hs : (activeWolves s).Nonempty then scheduler h s hs else Classical.arbitrary W

theorem sel_schedTotal [Nonempty W] {lt : W → W → Prop} (h : STO lt) :
    Sel (schedTotal h) := by
  intro s hs
  simp only [schedTotal, dite_eq_left hs]
  exact (scheduler_spec h s hs).1

/-- [LaTeX: thm:bi_admissibility_iff] For two or more wolves, backward induction is defined
exactly when the model has a queue and the vision resolves the head-count. -/
theorem bi_admissibility_iff (hcard : 2 ≤ Fintype.card W) (M : ExtModel W) :
    DefBI M ↔ M.ord ≠ none ∧ CountResolving W M.obs := by
  have : Nonempty W := Fintype.card_pos_iff.1 (by omega)
  constructor
  · rintro ⟨τ, hSel, hEq, -, hPI⟩
    refine ⟨?_, ?_⟩
    · intro hnone
      have hAut : Aut (W := W) M.ord = Set.univ := by rw [hnone]; rfl
      rw [hAut] at hEq
      exact no_equivariant_scheduler hcard ⟨τ, fun π s hs => hEq π (Set.mem_univ π) s hs⟩
    · intro a b ha1 ha2 hb1 hb2 hg
      have hmem : ∀ c, 1 ≤ c → c ≤ Fintype.card W →
          pathState τ (Fintype.card W - c) ∈ DSet τ := by
        intro c hc1 hc2
        refine ⟨⟨Fintype.card W - c, by omega, rfl⟩, ?_⟩
        apply Finset.card_pos.1
        rw [(path_counts hSel).1 _ (by omega)]
        omega
      have hview : ∀ c, 1 ≤ c → c ≤ Fintype.card W →
          viewOf M.obs (τ (pathState τ (Fintype.card W - c))) (pathState τ (Fintype.card W - c))
            = M.obs.g c := by
        intro c hc1 hc2
        have hne : (activeWolves (pathState τ (Fintype.card W - c))).Nonempty := (hmem c hc1 hc2).2
        rw [views_count M.obs _ (hSel _ hne), (path_counts hSel).1 _ (by omega)]
        congr 1
        omega
      have := hPI ⟨_, hmem a ha1 ha2⟩ ⟨_, hmem b hb1 hb2⟩
        (show viewOf M.obs _ _ = viewOf M.obs _ _ from by
          rw [hview a ha1 ha2, hview b hb1 hb2]; exact hg)
      have hpa := (path_counts hSel).1 (Fintype.card W - a) (by omega)
      have hpb := (path_counts hSel).1 (Fintype.card W - b) (by omega)
      have heq : pathState τ (Fintype.card W - a) = pathState τ (Fintype.card W - b) :=
        congrArg Subtype.val this
      rw [heq] at hpa
      omega
  · rintro ⟨hord, hcr⟩
    obtain ⟨lt, hlt⟩ := Option.ne_none_iff_exists'.1 hord
    have hsto : STO lt := M.ord_sto lt hlt
    refine ⟨schedTotal hsto, sel_schedTotal hsto, ?_, ?_, ?_⟩
    · intro π hπ s _
      rw [hlt] at hπ
      have : π = 1 := (aut_trivial.2 lt hsto ▸ hπ : π ∈ ({1} : Set (Equiv.Perm W)))
      subst this
      simp [permuteState_one]
    · intro h
      simp [modelGame]
    · intro a b hab
      obtain ⟨⟨ja, hja, hasa⟩, hnea⟩ := a.2
      obtain ⟨⟨jb, hjb, hbsb⟩, hneb⟩ := b.2
      apply Subtype.ext
      have hSel := sel_schedTotal hsto
      have hva := views_count M.obs _ (hSel _ hnea)
      have hvb := views_count M.obs _ (hSel _ hneb)
      have hab' : viewOf M.obs (schedTotal hsto a.1) a.1 = viewOf M.obs (schedTotal hsto b.1) b.1 := hab
      rw [hva, hvb] at hab'
      have hcardle : ∀ s : State W, (activeWolves s).card ≤ Fintype.card W := fun s => by
        simpa using Finset.card_le_univ (activeWolves s)
      have := hcr _ _ (Finset.card_pos.2 hnea) (hcardle _) (Finset.card_pos.2 hneb) (hcardle _) hab'
      exact (path_counts hSel).2 _ ⟨ja, hja, hasa⟩ _ ⟨jb, hjb, hbsb⟩ this

/-! ## Chapter 12 -/

/-- [LaTeX: def:outcome_evaluator] `Φ(k, EAT)`: the status a wolf ends with if it eats while `k`
wolves are alive and all later movers choose rationally. `Φ(k, WAIT) = WOLF`. -/
noncomputable def phiEat : ℕ → Status
  | 0 => Status.sheep
  | k + 1 =>
    open Classical in
    if k = 0 then Status.sheep
    else if Prefers (phiEat k) Status.wolf then Status.eaten else Status.sheep

/-- [LaTeX: def:outcome_evaluator] `Φ(k, d)`. -/
noncomputable def phi (k : ℕ) : Decision → Status
  | .eat => phiEat k
  | .wait => Status.wolf

/-- [LaTeX: def:outcome_evaluator] `dec(k)`: eat iff eating is strictly preferred to waiting. -/
noncomputable def decOf (k : ℕ) : Decision :=
  open Classical in
  if Prefers (phi k .eat) (phi k .wait) then Decision.eat else Decision.wait

theorem phiEat_succ {k : ℕ} (hk : 1 ≤ k) :
    phiEat (k + 1) = if decOf k = Decision.eat then Status.eaten else Status.sheep := by
  have hk0 : k ≠ 0 := by omega
  simp only [phiEat, decOf, phi, hk0, ite_false]
  by_cases h : Prefers (phiEat k) Status.wolf <;> simp [h]

/-- [LaTeX: lem:decide_recurrence] `dec(1) = EAT` and `dec(k+1) = EAT ↔ dec(k) = WAIT`. -/
theorem decide_recurrence :
    decOf 1 = Decision.eat ∧ ∀ k ≥ 1, (decOf (k + 1) = Decision.eat ↔ decOf k = Decision.wait) := by
  refine ⟨?_, fun k hk => ?_⟩
  · simp [decOf, phi, phiEat, Prefers]
  · have h1 := phiEat_succ hk
    have h2 : decOf (k + 1) = Decision.eat ↔ phiEat (k + 1) = Status.sheep := by
      unfold decOf phi
      rcases hv : phiEat (k + 1) <;> simp [Prefers]
    rw [h2, h1]
    cases hd : decOf k <;> simp

/-- [LaTeX: thm:internal_parity] A rational wolf with `k` wolves alive eats exactly when `k` is odd. -/
theorem internal_parity : ∀ k ≥ 1, (decOf k = Decision.eat ↔ k % 2 = 1) := by
  intro k hk
  induction k, hk using Nat.le_induction with
  | base => simp [decide_recurrence.1]
  | succ k hk ih =>
    rw [decide_recurrence.2 k hk]
    cases hd : decOf k <;> simp [hd] at ih ⊢ <;> omega

/-- [LaTeX: def:scheduled_run] The head-count rule `ρ_ℬ𝒥(k) = dec(k)` (`V = ℕ`). -/
noncomputable def rhoBI : ObsKind.count.V → Decision := fun k => decOf k

/-- [LaTeX: def:scheduled_run] `Step_{ρ,τ}`: the scheduled wolf eats if its rule says so. -/
def StepSched (k : ObsKind) (ρ : k.V → Decision) (τ : State W → W) (s s' : State W) : Prop :=
  (activeWolves s).Nonempty ∧ ρ (viewOf k (τ s) s) = Decision.eat ∧
    ∃ h : τ s ∈ activeWolves s, s' = applyEat s (τ s) h

/-- [LaTeX: def:scheduled_run] `Eaten(τ, ρ)`: the original sheep is eaten by a scheduled step. -/
def Eaten (k : ObsKind) (τ : State W → W) (ρ : k.V → Decision) : Prop :=
  ∃ s', StepSched k ρ τ (initState W) s' ∧ s'.val (Sum.inr ()) = Status.eaten

/-- [LaTeX: lem:eaten_iff_first_eat] The original sheep is eaten iff the first scheduled wolf eats. -/
theorem eaten_iff_first_eat (hcard : 1 ≤ Fintype.card W) {τ : State W → W} (hτ : Sel τ)
    (k : ObsKind) (ρ : k.V → Decision) :
    Eaten k τ ρ ↔ ρ (viewOf k (τ (initState W)) (initState W)) = Decision.eat := by
  have hne : (activeWolves (initState W)).Nonempty := by
    rw [initial_valid.1]
    exact Finset.univ_nonempty_iff.2 (Fintype.card_pos_iff.1 (by omega))
  constructor
  · rintro ⟨s', ⟨-, h, -⟩, -⟩
    exact h
  · intro h
    have hmem := hτ _ hne
    refine ⟨applyEat _ _ hmem, ⟨hne, h, hmem, rfl⟩, ?_⟩
    have := applyEat_val_sheep (initState W) (τ (initState W)) hmem
    rwa [initial_valid.2] at this

/-- [LaTeX: def:regime] The four regimes. -/
inductive Regime
  | R1
  | R2
  | R3
  | R4
  deriving DecidableEq

/-- [LaTeX: def:regime] `reg(ord, 𝒪)`. -/
def reg (M : ExtModel W) : Regime :=
  match M.ord, M.obs with
  | none, _ => .R1
  | some _, .count => .R2
  | some _, .exist => .R3
  | some _, .empty => .R4

theorem reg_eq_R1 (M : ExtModel W) : reg M = .R1 ↔ M.ord = none := by
  unfold reg
  rcases M.ord with _ | _ <;> rcases M.obs <;> simp

/-- [LaTeX: thm:regime_classification] For two or more wolves the four regimes give: no game,
parity, no meal under the existence sensor, no meal for blind wolves. -/
theorem regime_classification [Nonempty W] (hcard : 2 ≤ Fintype.card W) :
    (∀ M : ExtModel W, reg M = .R1 →
      ¬ DefBI M ∧ ∀ ρ : M.obs.V → Decision,
        eaters M.obs ρ (initState W) = ∅ ∨ 2 ≤ (eaters M.obs ρ (initState W)).card) ∧
    (∀ (lt : W → W → Prop) (h : STO lt),
      Eaten .count (schedTotal h) rhoBI ↔ Fintype.card W % 2 = 1) ∧
    (∀ (lt : W → W → Prop) (h : STO lt) (ρ : ObsKind.exist.V → Decision),
      MM .exist (W := W) ρ → ¬ Eaten .exist (schedTotal h) ρ) ∧
    (∀ (lt : W → W → Prop) (h : STO lt) (ρ : ObsKind.empty.V → Decision),
      MM .empty (W := W) ρ → ¬ Eaten .empty (schedTotal h) ρ) := by
  have hne : (activeWolves (initState W)).Nonempty := by
    rw [initial_valid.1]; exact Finset.univ_nonempty
  have hcardA : (activeWolves (initState W)).card = Fintype.card W := by
    rw [initial_valid.1, Finset.card_univ]
  refine ⟨fun M hM => ⟨?_, fun ρ => (all_or_nothing M.obs ρ).2.1 hcard⟩, ?_, ?_, ?_⟩
  · rw [bi_admissibility_iff hcard M]
    intro h
    exact h.1 ((reg_eq_R1 M).1 hM)
  · intro lt h
    have hS := sel_schedTotal h
    rw [eaten_iff_first_eat (by omega) hS]
    show decOf _ = _ ↔ _
    have : viewOf ObsKind.count (schedTotal h (initState W)) (initState W) = Fintype.card W := by
      simp [viewOf, hcardA]
    rw [this]
    exact internal_parity _ (by omega)
  · intro lt h ρ hρ
    have hS := sel_schedTotal h
    rw [eaten_iff_first_eat (by omega) hS]
    have hw := hS _ hne
    have hv : viewOf ObsKind.exist (schedTotal h (initState W)) (initState W) = true := by
      rw [viewExist_eq _ hw, hcardA]; simp [hcard]
    rw [hv]
    have hne' : (InfoSet .exist (schedTotal h (initState W)) true).Nonempty :=
      ((exist_info_sets _).2.2 hcard).2
    have := (last_wolf_optimality (W := W)).2.1 ρ hρ true ⟨_, hne'⟩
    rw [this]
    simp [rhoLast]
  · intro lt h ρ hρ
    have hS := sel_schedTotal h
    rw [eaten_iff_first_eat (by omega) hS]
    have hw := hS _ hne
    set w := schedTotal h (initState W) with hwdef
    have hmem : initState W ∈ InfoSet .empty w () := ⟨hw, rfl⟩
    have hunsafe : ¬ SafeEat .empty w () := by
      intro hsafe
      have := hsafe _ ⟨initState W, hmem, hw, rfl⟩
      have hc := (wolf_count_decrement (initState W) w hw).2.2
      rw [this, Finset.card_empty, hcardA] at hc
      omega
    have := hρ w () ⟨_, hmem⟩
    intro hcontra
    exact hunsafe (this.1 hcontra)

end WolvesSheep
