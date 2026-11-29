import Lean

namespace Phase3Abelian

def Bounded (xs : List Int) : Prop := ∀ x ∈ xs, -1 ≤ x ∧ x ≤ 2
def Zero (xs : List Int) : Prop := ∀ x ∈ xs, x = 0

private theorem sum_bounds (xs : List Int) (lo hi : Int)
    (h : ∀ x ∈ xs, lo ≤ x ∧ x ≤ hi) :
    lo * (xs.length : Int) ≤ xs.sum ∧ xs.sum ≤ hi * (xs.length : Int) := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    have hx := h x (by simp)
    have ht := ih (fun y hy => h y (by simp [hy]))
    simp only [List.length_cons, Int.natCast_succ, Int.mul_add, Int.mul_one, List.sum_cons]
    omega

private theorem sum_nonnegative (xs : List Int) (h : ∀ x ∈ xs, 0 ≤ x) : 0 ≤ xs.sum := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    exact Int.add_nonneg (h x (by simp)) (ih (fun y hy => h y (by simp [hy])))

private theorem sum_even (xs : List Int) (h : ∀ x ∈ xs, x%2 = 0) : xs.sum%2 = 0 := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    have hx := h x (by simp)
    have ht := ih (fun y hy => h y (by simp [hy]))
    simp only [List.sum_cons]
    omega

private theorem eq_zero_of_sum_zero (xs : List Int)
    (h : ∀ x ∈ xs, 0 ≤ x) (hs : xs.sum = 0) : Zero xs := by
  induction xs with
  | nil => simp [Zero]
  | cons x xs ih =>
    have hx := h x (by simp)
    have ht : ∀ y ∈ xs, 0 ≤ y := fun y hy => h y (by simp [hy])
    have hb : 0 ≤ xs.sum := sum_nonnegative xs ht
    simp only [List.sum_cons] at hs
    have hz := ih ht (by omega)
    intro y hy
    rcases List.mem_cons.mp hy with e | e
    · omega
    · exact hz y e

private theorem factor_between (t s a lo hi : Int) (ht : 0 < t)
    (he : s = a*t) (hl : lo*t < s) (hh : s < hi*t) : lo < a ∧ a < hi := by
  constructor
  · by_cases h : lo < a
    · exact h
    · have := Int.mul_le_mul_of_nonneg_right (show a ≤ lo by omega) (Int.le_of_lt ht)
      omega
  · by_cases h : a < hi
    · exact h
    · have := Int.mul_le_mul_of_nonneg_right (show hi ≤ a by omega) (Int.le_of_lt ht)
      omega

/-- First and final coefficients are a and b. Each middle coefficient shares
    the final coefficient's parity. The first coordinate is a multiple of
    2(k+4), where k is the number of middle coefficients. -/
theorem noRelation (xs : List Int) (a b z : Int) (ha : -1 ≤ a ∧ a ≤ 2)
    (hb : -1 ≤ b ∧ b ≤ 2) (hd : Bounded xs)
    (hp : ∀ x ∈ xs, (x+b)%2 = 0)
    (he : let t : Int := (xs.length : Int)+4
          a+xs.sum+b+t*b = z*(2*t)) : a = 0 ∧ Zero xs ∧ b = 0 := by
  let t : Int := (xs.length : Int)+4
  let s := a+xs.sum+b
  change s + t*b = z*(2*t) at he
  have ht : 0 < t := by dsimp [t]; omega
  have hs : s = (2*z-b)*t := by
    rw [Int.sub_mul, Int.mul_assoc, Int.mul_left_comm (2:Int) z]
    rw [Int.mul_comm t b] at he
    omega
  by_cases hEven : b%2 = 0
  · have hm : ∀ x ∈ xs, 0 ≤ x ∧ x ≤ 2 := by
      intro x hx
      have := hd x hx
      have := hp x hx
      omega
    have hsum := sum_bounds xs 0 2 hm
    simp only [Int.zero_mul] at hsum
    have hsumEven := sum_even xs (fun x hx => by have := hp x hx; omega)
    have hf := factor_between t s (2*z-b) (-2) 2 ht hs
      (by simp only [Int.neg_mul]; dsimp only [t, s]; omega)
      (by dsimp only [t, s]; omega)
    have hsz : s = 0 := by
      have hz : 2*z-b = 0 := by omega
      rw [hz, Int.zero_mul] at hs
      exact hs
    have haz : a = 0 := by dsimp only [s] at hsz; omega
    have hbz : b = 0 := by dsimp only [s] at hsz; omega
    exact ⟨haz, eq_zero_of_sum_zero xs (fun x hx => (hm x hx).1)
      (by dsimp only [s] at hsz; omega), hbz⟩
  · have hm : ∀ x ∈ xs, -1 ≤ x ∧ x ≤ 1 := by
      intro x hx
      have := hd x hx
      have := hp x hx
      omega
    have hsum := sum_bounds xs (-1) 1 hm
    exfalso
    have hf := factor_between t s (2*z-b) (-1) 1 ht hs
      (by simp only [Int.neg_mul, Int.one_mul] at *; dsimp only [t, s]; omega)
      (by simp only [Int.one_mul] at *; dsimp only [t, s]; omega)
    omega

def firstCoordinate (a : Int) (xs : List Int) (b : Int) : Int :=
  (a+xs.sum+((xs.length : Int)+5)*b) % (2*((xs.length : Int)+4))

def binaryCoordinates (xs : List Int) (b : Int) : List Int :=
  xs.map (fun x => (x+b)%2)

/-- Zero in the coordinate representation of the proposed finite group
    excludes every nonzero signed coefficient vector. -/
theorem coordinatesNoRelation (xs : List Int) (a b : Int) (ha : -1 ≤ a ∧ a ≤ 2)
    (hb : -1 ≤ b ∧ b ≤ 2) (hd : Bounded xs) (hf : firstCoordinate a xs b = 0)
    (hrest : Zero (binaryCoordinates xs b)) : a = 0 ∧ Zero xs ∧ b = 0 := by
  let t : Int := (xs.length : Int)+4
  let s := a+xs.sum+(t+1)*b
  change s % (2*t) = 0 at hf
  have he := Int.emod_add_ediv s (2*t)
  rw [hf, Int.zero_add, Int.mul_comm (2*t)] at he
  apply noRelation xs a b (s / (2*t)) ha hb hd
  · intro x hx
    exact hrest ((x+b)%2) (List.mem_map.mpr ⟨x, hx, rfl⟩)
  · change a+xs.sum+b+t*b = (s / (2*t))*(2*t)
    have hsum : s = a+xs.sum+b+t*b := by
      dsimp only [s]
      rw [Int.add_mul, Int.one_mul]
      omega
    exact hsum.symm.trans he.symm

-- The translation-chain representatives. After a 0 only binary digits remain.
def binary : Nat → List (List Int)
  | 0 => [[]]
  | n+1 => (binary n).map (0 :: ·) ++ (binary n).map (1 :: ·)

def chain : Nat → List (List Int)
  | 0 => [[]]
  | n+1 => (binary n).map (0 :: ·) ++ ((chain n).map (1 :: ·) ++ (chain n).map (2 :: ·))

inductive Diff : List Int → List Int → Prop
  | nil : Diff [] []
  | cons {a b xs ys} : -1 ≤ a-b → a-b ≤ 2 → Diff xs ys → Diff (a::xs) (b::ys)

private theorem binary_diff (n : Nat) {xs ys : List Int}
    (hx : xs ∈ chain n ∨ xs ∈ binary n) (hy : ys ∈ binary n) : Diff xs ys := by
  induction n generalizing xs ys with
  | zero =>
    simp [chain, binary] at hx hy
    subst xs; subst ys
    exact .nil
  | succ n ih =>
    simp only [binary, chain, List.mem_append, List.mem_map] at hx hy
    rcases hx with ((⟨x, h, rfl⟩ | ⟨x, h, rfl⟩ | ⟨x, h, rfl⟩) |
      (⟨x, h, rfl⟩ | ⟨x, h, rfl⟩)) <;>
      rcases hy with ⟨y, g, rfl⟩ | ⟨y, g, rfl⟩ <;>
      exact .cons (by omega) (by omega) (ih (by first | exact Or.inl h | exact Or.inr h) g)

theorem both_orientations (n : Nat) {xs ys : List Int}
    (hx : xs ∈ chain n) (hy : ys ∈ chain n) : Diff xs ys ∨ Diff ys xs := by
  induction n generalizing xs ys with
  | zero =>
    simp [chain] at hx hy
    subst xs; subst ys
    exact Or.inl .nil
  | succ n ih =>
    simp only [chain, List.mem_append, List.mem_map] at hx hy
    rcases hx with ⟨x, h, rfl⟩ | ⟨x, h, rfl⟩ | ⟨x, h, rfl⟩ <;>
      rcases hy with ⟨y, g, rfl⟩ | ⟨y, g, rfl⟩ | ⟨y, g, rfl⟩
    all_goals first
      | exact Or.inl (.cons (by omega) (by omega)
          (binary_diff n (by first | exact Or.inl h | exact Or.inr h) g))
      | exact Or.inr (.cons (by omega) (by omega)
          (binary_diff n (by first | exact Or.inl g | exact Or.inr g) h))
      | rcases ih h g with e | e
        · exact Or.inl (.cons (by omega) (by omega) e)
        · exact Or.inr (.cons (by omega) (by omega) e)

theorem len_binary (n : Nat) : (binary n).length = 2^n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    simp only [binary, List.length_append, List.length_map, ih, Nat.pow_succ]
    omega

theorem len_chain (n : Nat) : (chain (n+1)).length = (n+3)*2^n := by
  induction n with
  | zero => rfl
  | succ n ih =>
    change ((binary (n+1)).map (0 :: ·) ++
      ((chain (n+1)).map (1 :: ·) ++ (chain (n+1)).map (2 :: ·))).length
      = (n+1+3)*2^(n+1)
    simp only [List.length_append, List.length_map, len_binary, ih]
    rw [Nat.pow_succ, show n+1+3 = (n+3)+1 by omega,
        Nat.add_mul (n+3) 1 (2^n*2), Nat.one_mul, ← Nat.mul_assoc (n+3) (2^n) 2]
    omega

theorem nodup_map_of_separates {α β : Type} (f : α → β) (xs : List α)
    (hn : xs.Nodup) (hf : ∀ a ∈ xs, ∀ b ∈ xs, f a = f b → a = b) :
    (xs.map f).Nodup := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.map_cons, List.nodup_cons]
    have nd := List.nodup_cons.mp hn
    constructor
    · intro hm
      obtain ⟨y, hy, he⟩ := List.mem_map.mp hm
      have := hf y (by simp [hy]) x (by simp) he
      exact nd.1 (this ▸ hy)
    · exact ih nd.2 (fun a ha b hb => hf a (by simp [ha]) b (by simp [hb]))

private theorem nodup_append {α : Type} (xs ys : List α) (hx : xs.Nodup) (hy : ys.Nodup)
    (hd : ∀ x ∈ xs, x ∉ ys) : (xs++ys).Nodup := by
  induction xs with
  | nil => exact hy
  | cons x xs ih =>
    have h := List.nodup_cons.mp hx
    apply List.nodup_cons.mpr
    refine ⟨?_, ih h.2 (fun a ma => hd a (by simp [ma]))⟩
    intro hm
    rcases List.mem_append.mp hm with e | e
    · exact h.1 e
    · exact hd x (by simp) e

private theorem nodup_prefix (a : Int) (xs : List (List Int)) (h : xs.Nodup) :
    (xs.map (a :: ·)).Nodup :=
  nodup_map_of_separates _ _ h (fun _ _ _ _ he => (List.cons.inj he).2)

private theorem disjoint_prefix {a b : Int} (h : a ≠ b) (xs ys : List (List Int)) :
    ∀ x ∈ xs.map (a :: ·), x ∉ ys.map (b :: ·) := by
  intro x hx hy
  obtain ⟨u, _, hu⟩ := List.mem_map.mp hx
  obtain ⟨v, _, hv⟩ := List.mem_map.mp hy
  exact h (List.cons.inj (hu.trans hv.symm)).1

theorem nd_binary (n : Nat) : (binary n).Nodup := by
  induction n with
  | zero => simp [binary]
  | succ n ih =>
    exact nodup_append _ _ (nodup_prefix _ _ ih) (nodup_prefix _ _ ih)
      (disjoint_prefix (by omega) _ _)

theorem nd_chain (n : Nat) : (chain n).Nodup := by
  induction n with
  | zero => simp [chain]
  | succ n ih =>
    apply nodup_append _ _ (nodup_prefix _ _ (nd_binary n))
    · exact nodup_append _ _ (nodup_prefix _ _ ih) (nodup_prefix _ _ ih)
        (disjoint_prefix (by omega) _ _)
    · intro x hx hy
      rcases List.mem_append.mp hy with h | h
      · exact disjoint_prefix (by omega) _ _ x hx h
      · exact disjoint_prefix (by omega) _ _ x hx h

private theorem nodup_subset_length {α : Type} [BEq α] [LawfulBEq α]
    (xs ys : List α) (h : xs.Nodup) (hs : ∀ x ∈ xs, x ∈ ys) :
    xs.length ≤ ys.length := by
  induction xs generalizing ys with
  | nil => simp
  | cons x xs ih =>
    have hp := List.nodup_cons.mp h
    have hx := hs x (by simp)
    have hb := ih (ys.erase x) hp.2 (by
      intro y hy
      have hne : x ≠ y := fun e => hp.1 (e ▸ hy)
      rw [List.mem_erase_of_ne hne.symm]
      exact hs y (by simp [hy]))
    rw [List.length_erase_of_mem hx] at hb
    have hpos : 0 < ys.length := List.length_pos_of_mem hx
    simp only [List.length_cons]
    omega

/-- Cardinality lower bound for any evaluation into M residues that separates
    both orientations of all allowed differences of length n+1. -/
theorem groupOrderLower (n M : Nat) (eval : List Int → Fin M)
    (safe : ∀ xs ys, xs ∈ chain (n+1) → ys ∈ chain (n+1) →
      Diff xs ys → eval xs = eval ys → xs = ys) :
    (n+3)*2^n ≤ M := by
  let values := (chain (n+1)).map eval
  have hv : values.Nodup := nodup_map_of_separates _ _ (nd_chain _) (by
    intro xs hx ys hy h
    rcases both_orientations _ hx hy with e | e
    · exact safe xs ys hx hy e h
    · exact (safe ys xs hy hx e h.symm).symm)
  have hc := nodup_subset_length values (List.finRange M) hv (by
    intro x _
    exact List.mem_ofFn.mpr ⟨x, rfl⟩)
  simpa [values, len_chain] using hc

theorem matchingOrder (k : Nat) : 2*(k+4)*2^k = (k+4)*2^(k+1) := by
  rw [Nat.pow_succ, ← Nat.mul_assoc, Nat.mul_comm ((k+4)*2^k) 2, Nat.mul_assoc]

theorem diff_bounded {xs ys : List Int} (h : Diff xs ys) :
    Bounded (List.zipWith (· - ·) xs ys) := by
  induction h with
  | nil => simp [Bounded]
  | cons h₁ h₂ ht ih =>
    intro x hx
    rcases List.mem_cons.mp hx with e | e
    · subst x; exact ⟨h₁, h₂⟩
    · exact ih x e

theorem diff_zero_eq {xs ys : List Int} (h : Diff xs ys)
    (hz : Zero (List.zipWith (· - ·) xs ys)) : xs = ys := by
  induction h with
  | nil => rfl
  | @cons a b xs ys h₁ h₂ ht ih =>
    have hhead := hz (a-b) (by simp [List.zipWith])
    have htail := ih (fun x hx => hz x (by simp [List.zipWith, hx]))
    have hab : a = b := by omega
    rw [hab, htail]

/-- Form of the lower bound used for any labeled finite abelian group.
    The interface records that evaluation respects subtraction on equal-length
    lists; it suffices to require this on the chain representatives. -/
theorem lowerFromNoRelation (n M : Nat) (eval : List Int → Fin M) (zero : Fin M)
    (linear : ∀ xs ys, Diff xs ys → eval xs = eval ys → eval (List.zipWith (· - ·) xs ys) = zero)
    (safe : ∀ xs, xs.length = n+1 → Bounded xs → eval xs = zero → Zero xs) :
    (n+3)*2^n ≤ M := by
  have length_binary_member (k : Nat) (xs : List Int) (h : xs ∈ binary k) :
      xs.length = k := by
    induction k generalizing xs with
    | zero => simp [binary] at h; simp [h]
    | succ k ih =>
      simp only [binary, List.mem_append, List.mem_map] at h
      rcases h with ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩ <;> simp [ih _ hu]
  have length_chain_member (k : Nat) (xs : List Int) (h : xs ∈ chain k) :
      xs.length = k := by
    induction k generalizing xs with
    | zero => simp [chain] at h; simp [h]
    | succ k ih =>
      simp only [chain, List.mem_append, List.mem_map] at h
      rcases h with ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩
      · simp [length_binary_member _ _ hu]
      · simp [ih _ hu]
      · simp [ih _ hu]
  apply groupOrderLower n M eval
  intro xs ys hx hy hdiff he
  apply diff_zero_eq hdiff
  have hlx := length_chain_member _ _ hx
  have hly := length_chain_member _ _ hy
  exact safe _ (by simp [hlx, hly]) (diff_bounded hdiff) (linear xs ys hdiff he)

/-- The order of the proposed group is the universal lower bound for k+2
    variables in the signed-relation model. -/
theorem optimalLower (k M : Nat) (eval : List Int → Fin M) (zero : Fin M)
    (linear : ∀ xs ys, Diff xs ys → eval xs = eval ys → eval (List.zipWith (· - ·) xs ys) = zero)
    (safe : ∀ xs, xs.length = k+2 → Bounded xs → eval xs = zero → Zero xs) :
    2*(k+4)*2^k ≤ M := by
  rw [matchingOrder]
  exact lowerFromNoRelation (k+1) M eval zero linear safe

#print axioms noRelation
#print axioms coordinatesNoRelation
#print axioms groupOrderLower
#print axioms lowerFromNoRelation
#print axioms matchingOrder
#print axioms optimalLower

end Phase3Abelian
