import WolvesSheep.Impossibility

/-!
# Worst-case safety, the last-wolf rule and Coffman deadlock (chapters 9 and 10)

For the existence sensor `𝒪_exist` the value set is `Bool`; `false` is the value `0`
("no other wolf") and `true` is the value `1` of the LaTeX text.
-/

set_option linter.unusedSectionVars false

namespace WolvesSheep

variable {W : Type*} [Fintype W] [DecidableEq W]

/-! ## Chapter 9 -/

/-- [LaTeX: def:info_set] `𝒦_w(v)`. -/
def InfoSet (k : ObsKind) (w : W) (v : k.V) : Set (State W) :=
  {s | w ∈ activeWolves s ∧ viewOf k w s = v}

/-- [LaTeX: def:worst_case_safety] `Out_w(v)`: states reachable by `w` eating from `𝒦_w(v)`. -/
def Out (k : ObsKind) (w : W) (v : k.V) : Set (State W) :=
  {s' | ∃ s ∈ InfoSet k w v, ∃ hw : w ∈ activeWolves s, s' = applyEat s w hw}

/-- [LaTeX: def:worst_case_safety] `Safe_w(v, EAT)`: no wolf is left after eating. -/
def SafeEat (k : ObsKind) (w : W) (v : k.V) : Prop :=
  ∀ s' ∈ Out k w v, activeWolves s' = ∅

/-- [LaTeX: def:worst_case_safety] `Safe_w(v, d)`; waiting is always safe. -/
def Safe (k : ObsKind) (w : W) (v : k.V) : Decision → Prop
  | .eat => SafeEat k w v
  | .wait => True

/-- [LaTeX: def:maximin_policy] `MM(ρ)`: eat exactly when eating is worst-case safe. -/
def MM (k : ObsKind) (ρ : k.V → Decision) : Prop :=
  ∀ (w : W) (v : k.V), (InfoSet k w v).Nonempty → (ρ v = Decision.eat ↔ SafeEat k w v)

/-- [LaTeX: def:last_wolf_rule] `ρ_last`: eat iff no other wolf exists (`false = 0`). -/
def rhoLast : ObsKind.exist.V → Decision :=
  fun v => if v = false then Decision.eat else Decision.wait

/-- [LaTeX: def:run_semantics] `Step_ρ`. -/
def Step (k : ObsKind) (ρ : k.V → Decision) (s s' : State W) : Prop :=
  ∃ w, ∃ hw : w ∈ activeWolves s, ρ (viewOf k w s) = Decision.eat ∧ s' = applyEat s w hw

/-- [LaTeX: def:run_semantics] `Reach_ρ`, the least set containing `s₀` closed under `Step_ρ`. -/
inductive Reach (k : ObsKind) (ρ : k.V → Decision) : State W → Prop
  | init : Reach k ρ (initState W)
  | step {s s' : State W} : Reach k ρ s → Step k ρ s s' → Reach k ρ s'

/-- A state in which `w` is the only wolf. -/
def stateAlone (w : W) : State W where
  val := Sum.elim (fun u => if u = w then Status.wolf else Status.eaten) (fun _ => Status.sheep)
  sheep₀_ne_wolf := by simp
  unique_sheep := by
    refine ⟨Sum.inr (), by simp, ?_⟩
    rintro (u | u) hu
    · simp at hu
      split_ifs at hu
    · rfl

theorem activeWolves_stateAlone (w : W) : activeWolves (stateAlone w) = {w} := by
  ext u
  simp [mem_activeWolves, stateAlone]

/-- Under `𝒪_exist` the view is `true` exactly when at least two wolves live. -/
theorem viewExist_eq (s : State W) {w : W} (hw : w ∈ activeWolves s) :
    viewOf .exist w s = decide (2 ≤ (activeWolves s).card) :=
  views_count .exist s hw

/-- [LaTeX: lem:exist_info_sets] Information sets under the existence sensor. -/
theorem exist_info_sets (w : W) :
    InfoSet .exist w false = {s | activeWolves s = {w}} ∧
    InfoSet .exist w true = {s | w ∈ activeWolves s ∧ 2 ≤ (activeWolves s).card} ∧
    (2 ≤ Fintype.card W →
      (InfoSet .exist w false).Nonempty ∧ (InfoSet .exist w true).Nonempty) := by
  refine ⟨?_, ?_, fun hcard => ⟨?_, ?_⟩⟩
  · ext s
    simp only [InfoSet, Set.mem_ofPred_eq]
    constructor
    · rintro ⟨hw, hv⟩
      rw [viewExist_eq s hw] at hv
      have h1 : (activeWolves s).card < 2 := by simpa using hv
      have h2 : 0 < (activeWolves s).card := Finset.card_pos.2 ⟨w, hw⟩
      obtain ⟨a, ha⟩ := Finset.card_eq_one.1 (by omega : (activeWolves s).card = 1)
      rw [ha] at hw ⊢
      simp at hw
      rw [hw]
    · intro h
      have hw : w ∈ activeWolves s := by rw [h]; simp
      refine ⟨hw, ?_⟩
      rw [viewExist_eq s hw, h]
      simp
  · ext s
    simp only [InfoSet, Set.mem_ofPred_eq]
    constructor
    · rintro ⟨hw, hv⟩
      rw [viewExist_eq s hw] at hv
      exact ⟨hw, by simpa using hv⟩
    · rintro ⟨hw, h⟩
      refine ⟨hw, ?_⟩
      rw [viewExist_eq s hw]
      simpa using h
  · have hw : w ∈ activeWolves (stateAlone w) := by rw [activeWolves_stateAlone]; simp
    refine ⟨stateAlone w, hw, ?_⟩
    rw [viewExist_eq _ hw, activeWolves_stateAlone]
    simp
  · refine ⟨initState W, ?_⟩
    have hw : w ∈ activeWolves (initState W) := by rw [initial_valid.1]; simp
    refine ⟨hw, ?_⟩
    rw [viewExist_eq _ hw, initial_valid.1, Finset.card_univ]
    simpa using hcard

theorem safeEat_iff {w : W} {v : Bool} (hne : (InfoSet .exist w v).Nonempty) :
    SafeEat .exist w v ↔ v = false := by
  obtain ⟨s0, hs0⟩ := hne
  have hw : w ∈ activeWolves s0 := hs0.1
  cases v
  · simp only [iff_true]
    rintro s' ⟨s, hs, hws, rfl⟩
    have hs' : s ∈ InfoSet .exist w false := hs
    rw [(exist_info_sets w).1] at hs'
    have hA : activeWolves s = {w} := hs'
    rw [(wolf_count_decrement s w hws).2.1, hA]
    simp
  · simp only [Bool.true_eq_false, iff_false]
    intro hsafe
    have hs0' : s0 ∈ InfoSet .exist w true := hs0
    rw [(exist_info_sets w).2.1] at hs0'
    have h2 := hs0'.2
    have := hsafe _ ⟨s0, hs0, hw, rfl⟩
    have hc := (wolf_count_decrement s0 w hw).2.2
    rw [this, Finset.card_empty] at hc
    omega

/-- No step is possible from the initial state when at least two wolves live and everybody follows
`ρ_last`. -/
theorem no_step_init (hcard : 2 ≤ Fintype.card W) (s' : State W) :
    ¬ Step .exist rhoLast (initState W) s' := by
  rintro ⟨w, hw, hv, -⟩
  rw [viewExist_eq _ hw, initial_valid.1, Finset.card_univ] at hv
  simp [rhoLast, hcard] at hv

/-- [LaTeX: thm:last_wolf_optimality] The last-wolf rule is the unique worst-case safe policy
under `𝒪_exist`, and with two or more wolves the original sheep is never eaten. -/
theorem last_wolf_optimality :
    MM .exist (W := W) rhoLast ∧
    (∀ ρ : ObsKind.exist.V → Decision, MM .exist (W := W) ρ →
      ∀ v, (∃ w : W, (InfoSet .exist w v).Nonempty) → ρ v = rhoLast v) ∧
    (2 ≤ Fintype.card W →
      (∀ s : State W, Reach .exist rhoLast s ↔ s = initState W) ∧
      ∀ s : State W, Reach .exist rhoLast s → currentSheep s = Sum.inr ()) := by
  refine ⟨?_, ?_, fun hcard => ?_⟩
  · intro w v hne
    rw [safeEat_iff hne]
    simp [rhoLast]
  · intro ρ hρ v ⟨w, hne⟩
    have h1 := hρ w v hne
    rw [safeEat_iff hne] at h1
    cases hv : ρ v <;> cases v <;> simp_all [rhoLast]
  · have hreach : ∀ s : State W, Reach .exist rhoLast s ↔ s = initState W := by
      intro s
      constructor
      · intro h
        induction h with
        | init => rfl
        | step hs hstep ih =>
          subst ih
          exact absurd hstep (no_step_init hcard _)
      · rintro rfl
        exact Reach.init
    refine ⟨hreach, fun s hs => ?_⟩
    rw [(hreach s).1 hs]
    exact initial_valid.2

/-! ## Chapter 10 -/

/-- [LaTeX: def:wait_for_graph] `E_s`: a waiting wolf points at every other living wolf. -/
def waitFor (k : ObsKind) (ρ : k.V → Decision) (s : State W) (w u : W) : Prop :=
  w ∈ activeWolves s ∧ u ∈ activeWolves s ∧ w ≠ u ∧ ρ (viewOf k w s) = Decision.wait

/-- [LaTeX: def:wait_for_graph] `E_s⁺`, the transitive closure. -/
def waitForPlus (k : ObsKind) (ρ : k.V → Decision) (s : State W) : W → W → Prop :=
  Relation.TransGen (waitFor k ρ s)

/-- [LaTeX: def:coffman_conditions] `C₁`: every wolf owns its own state (`holder(r_w) = w`). -/
def C1 (s : State W) : Prop :=
  ∀ w ∈ activeWolves s, ∃! u, u ∈ activeWolves s ∧ u = w

/-- [LaTeX: def:coffman_conditions] `C₂`: a waiting wolf keeps its state and waits for another. -/
def C2 (k : ObsKind) (ρ : k.V → Decision) (s : State W) : Prop :=
  ∀ w ∈ activeWolves s, ρ (viewOf k w s) = Decision.wait →
    s.val (Sum.inl w) = Status.wolf ∧ ∃ u, waitFor k ρ s w u

/-- [LaTeX: def:coffman_conditions] `C₃`: no meal removes another living wolf. -/
def C3 (s : State W) : Prop :=
  ∀ (w u : W) (hw : w ∈ activeWolves s), u ∈ activeWolves s → w ≠ u →
    u ∈ activeWolves (applyEat s w hw)

/-- [LaTeX: def:coffman_conditions] `C₄`: some wolf waits, in the end, for itself. -/
def C4 (k : ObsKind) (ρ : k.V → Decision) (s : State W) : Prop :=
  ∃ w ∈ activeWolves s, waitForPlus k ρ s w w

/-- [LaTeX: def:coffman_conditions] `Dead(ρ, s)`: wolves remain but no step is possible. -/
def Dead (k : ObsKind) (ρ : k.V → Decision) (s : State W) : Prop :=
  (activeWolves s).Nonempty ∧ ¬ ∃ s', Step k ρ s s'

/-- [LaTeX: lem:c1_c3_always] Mutual exclusion and no preemption hold in every state. -/
theorem c1_c3_always (s : State W) : C1 s ∧ C3 s := by
  refine ⟨fun w hw => ⟨w, ⟨hw, rfl⟩, fun u hu => hu.2⟩, ?_⟩
  intro w u hw hu hne
  rw [(wolf_count_decrement s w hw).2.1]
  exact Finset.mem_erase.2 ⟨Ne.symm hne, hu⟩

/-- [LaTeX: lem:wait_for_complete] If all wolves wait, the wait-for graph is complete and cyclic. -/
theorem wait_for_complete (k : ObsKind) (ρ : k.V → Decision) (s : State W)
    (hcard : 2 ≤ (activeWolves s).card)
    (hall : ∀ w ∈ activeWolves s, ρ (viewOf k w s) = Decision.wait) :
    (∀ w u, waitFor k ρ s w u ↔ (w ∈ activeWolves s ∧ u ∈ activeWolves s ∧ w ≠ u)) ∧
      C4 k ρ s := by
  have hiff : ∀ w u, waitFor k ρ s w u ↔ (w ∈ activeWolves s ∧ u ∈ activeWolves s ∧ w ≠ u) :=
    fun w u => ⟨fun h => ⟨h.1, h.2.1, h.2.2.1⟩, fun h => ⟨h.1, h.2.1, h.2.2, hall w h.1⟩⟩
  refine ⟨hiff, ?_⟩
  obtain ⟨w, hw, u, hu, hne⟩ := Finset.one_lt_card.1 (by omega : 1 < (activeWolves s).card)
  exact ⟨w, hw, Relation.TransGen.tail (Relation.TransGen.single ((hiff w u).2 ⟨hw, hu, hne⟩))
    ((hiff u w).2 ⟨hu, hw, Ne.symm hne⟩)⟩

/-- [LaTeX: thm:coffman_deadlock_with_grass] With grass, `ρ_last` yields all four Coffman
conditions in every reachable state, nothing ever happens, and the sheep is never eaten. -/
theorem coffman_deadlock_with_grass (hcard : 2 ≤ Fintype.card W) :
    ∀ s : State W, Reach .exist rhoLast s →
      C1 s ∧ C2 .exist rhoLast s ∧ C3 s ∧ C4 .exist rhoLast s ∧ Dead .exist rhoLast s ∧
        currentSheep s = Sum.inr () := by
  intro s hs
  have hs0 : s = initState W := ((last_wolf_optimality.2.2 hcard).1 s).1 hs
  subst hs0
  have hA : activeWolves (initState W) = Finset.univ := initial_valid.1
  have hall : ∀ w ∈ activeWolves (initState W),
      rhoLast (viewOf .exist w (initState W)) = Decision.wait := by
    intro w hw
    rw [viewExist_eq _ hw, hA, Finset.card_univ]
    simp [rhoLast, hcard]
  have hcard' : 2 ≤ (activeWolves (initState W)).card := by rw [hA, Finset.card_univ]; exact hcard
  have hne : (activeWolves (initState W)).Nonempty := by
    rw [hA]; exact Finset.univ_nonempty_iff.2 (Fintype.card_pos_iff.1 (by omega))
  obtain ⟨hc1, hc3⟩ := c1_c3_always (initState W)
  obtain ⟨hcomp, hc4⟩ := wait_for_complete .exist rhoLast (initState W) hcard' hall
  refine ⟨hc1, ?_, hc3, hc4, ⟨hne, fun ⟨s', h⟩ => no_step_init hcard s' h⟩, initial_valid.2⟩
  intro w hw _
  refine ⟨mem_activeWolves.1 hw, ?_⟩
  have : Nontrivial W := Fintype.one_lt_card_iff_nontrivial.1 (by omega)
  obtain ⟨u, hu⟩ := exists_ne w
  exact ⟨u, (hcomp w u).2 ⟨hw, by rw [hA]; simp, Ne.symm hu⟩⟩

/-! ### Without grass -/

/-- [LaTeX: def:grassless_model] The extended status alphabet `Σ_X = Σ ∪ {STARVED}`. -/
inductive StatusX
  | wolf
  | sheep
  | eaten
  | starved
  deriving DecidableEq

/-- [LaTeX: def:grassless_model] `𝒮_X`: states over `Σ_X`. -/
@[ext]
structure StateX (W : Type*) where
  val : Entity W → StatusX
  sheep₀_ne_wolf : val (Sum.inr ()) ≠ StatusX.wolf
  unique_sheep : ∃! e, val e = StatusX.sheep

/-- Embedding `Σ ⊆ Σ_X`. -/
def Status.toX : Status → StatusX
  | .wolf => .wolf
  | .sheep => .sheep
  | .eaten => .eaten

/-- [LaTeX: def:grassless_model] `W(s)` for states over `Σ_X`. -/
def activeWolvesX (s : StateX W) : Finset W :=
  Finset.univ.filter fun w => s.val (Sum.inl w) = StatusX.wolf

/-- [LaTeX: def:grassless_model] `Starv(s, s')`: all waiting wolves starve simultaneously.
It is stated for `s ∈ 𝒮 ⊆ 𝒮_X`, the states reachable in the grass model. -/
def Starv (k : ObsKind) (ρ : k.V → Decision) (s : State W) (s' : StateX W) : Prop :=
  (activeWolves s).Nonempty ∧ eaters k ρ s = ∅ ∧
  (∀ w ∈ activeWolves s, s'.val (Sum.inl w) = StatusX.starved) ∧
  ∀ e : Entity W, (∀ w ∈ activeWolves s, e ≠ Sum.inl w) → s'.val e = (s.val e).toX

/-- [LaTeX: def:grassless_model] `Legal(s)`: at most one eater per step. -/
def Legal (k : ObsKind) (ρ : k.V → Decision) (s : State W) : Prop :=
  (eaters k ρ s).card ≤ 1

/-- The state in which every wolf has starved and the original sheep is untouched. -/
def starvedState (W : Type*) : StateX W where
  val := Sum.elim (fun _ => StatusX.starved) (fun _ => StatusX.sheep)
  sheep₀_ne_wolf := by simp
  unique_sheep := by
    refine ⟨Sum.inr (), by simp, ?_⟩
    rintro (u | u) hu
    · simp at hu
    · rfl

/-- [LaTeX: thm:starvation_or_collision_without_grass] Without grass, either all wolves starve
together while the sheep lives, or all of them eat at once, which is not a legal step. -/
theorem starvation_or_collision_without_grass (hcard : 2 ≤ Fintype.card W)
    (k : ObsKind) (ρ : k.V → Decision) :
    (eaters k ρ (initState W) = ∅ →
      ∃! s' : StateX W, Starv k ρ (initState W) s' ∧ activeWolvesX s' = ∅ ∧
        s'.val (Sum.inr ()) = StatusX.sheep) ∧
    ((eaters k ρ (initState W)).Nonempty → ¬ Legal k ρ (initState W)) := by
  have hA : activeWolves (initState W) = Finset.univ := initial_valid.1
  have hne : (activeWolves (initState W)).Nonempty := by
    rw [hA]; exact Finset.univ_nonempty_iff.2 (Fintype.card_pos_iff.1 (by omega))
  refine ⟨fun hE => ?_, fun hE => ?_⟩
  · refine ⟨starvedState W, ⟨⟨hne, hE, ?_, ?_⟩, ?_, rfl⟩, ?_⟩
    · intro w _; rfl
    · rintro (w | u) h
      · exact absurd rfl (h w (by rw [hA]; simp))
      · rfl
    · ext w
      simp [activeWolvesX, starvedState]
    · rintro s' ⟨⟨-, -, hstarve, hrest⟩, -, -⟩
      apply StateX.ext
      funext e
      rcases e with w | u
      · rw [hstarve w (by rw [hA]; simp)]; rfl
      · rw [hrest _ (fun w _ => by simp)]; rfl
  · rcases (all_or_nothing k ρ).1 (initState W) with h | h
    · rw [h] at hE; simp at hE
    · intro hl
      unfold Legal at hl
      rw [h, hA, Finset.card_univ] at hl
      omega

end WolvesSheep
