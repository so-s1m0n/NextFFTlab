import Lean

namespace Phase3Cyclic

-- Least significant coefficient first.
def bits : List Int → Int
  | [] => 0
  | d :: ds => d + 2 * bits ds

def scale : List Int → Int
  | [] => 1
  | _ :: ds => 2 * scale ds

def Bounded (ds : List Int) : Prop := ∀ d ∈ ds, -1 ≤ d ∧ d ≤ 2

def Zero (ds : List Int) : Prop := ∀ d ∈ ds, d = 0

theorem scale_eq_pow (ds : List Int) : scale ds = 2 ^ ds.length := by
  induction ds with
  | nil => rfl
  | cons d ds ih => simp [scale, ih, Int.pow_succ, Int.mul_comm]

/-- The discrepancy counts outgoing carries, even with an incoming carry. -/
theorem carry (ds : List Int) (hd : Bounded ds) (c q : Int)
    (hc : 0 ≤ c ∧ c ≤ 1) (he : bits ds + c = q * scale ds) :
    let r := ds.sum + c - q
    (0 ≤ r ∧ r ≤ (ds.length : Int)) ∧ (r = 0 → c = 0 → Zero ds) := by
  induction ds generalizing c with
  | nil =>
    simp [bits, scale, Zero] at he ⊢
    omega
  | cons d ds ih =>
    have hbound := hd d (by simp)
    have htail : Bounded ds := fun x hx => hd x (by simp [hx])
    have hscale : scale (d :: ds) = 2 * scale ds := rfl
    rw [hscale, ← Int.mul_left_comm (2 : Int) q] at he
    change d + 2 * bits ds + c = 2 * (q * scale ds) at he
    let next := q * scale ds - bits ds
    have hstep : d + c = 2 * next := by dsimp [next]; omega
    have hn : 0 ≤ next ∧ next ≤ 1 := by omega
    have hnext : bits ds + next = q * scale ds := by dsimp [next]; omega
    obtain ⟨hr, hz⟩ := ih htail next hn hnext
    have hsum : (d :: ds).sum + c - q = (ds.sum + next - q) + next := by
      simp only [List.sum_cons]
      omega
    change (0 ≤ (d :: ds).sum + c - q ∧ _ ≤ _) ∧
      ((d :: ds).sum + c - q = 0 → c = 0 → Zero (d :: ds))
    rw [hsum]
    constructor
    · simp only [List.length_cons, Int.natCast_succ]
      omega
    · intro hzero hcin
      have hnzero : next = 0 := by omega
      have hdzero : d = 0 := by omega
      have hds := hz (by omega) hnzero
      intro x hx
      rcases List.mem_cons.mp hx with h | h
      · omega
      · exact hds x h

/-- A signed incoming carry stays in any integer interval containing [0, 1]. -/
theorem carryRange (ds : List Int) (hd : Bounded ds) (l u c q : Int)
    (hl : l ≤ 0) (hu : 1 ≤ u)
    (hc : l ≤ c ∧ c ≤ u) (he : bits ds + c = q * scale ds) :
    l * (ds.length : Int) ≤ ds.sum + c - q ∧
    ds.sum + c - q ≤ u * (ds.length : Int) := by
  induction ds generalizing c with
  | nil =>
    simp [bits, scale] at he
    simp [he]
  | cons d ds ih =>
    have hbound := hd d (by simp)
    have htail : Bounded ds := fun x hx => hd x (by simp [hx])
    have hscale : scale (d :: ds) = 2 * scale ds := rfl
    rw [hscale, ← Int.mul_left_comm (2 : Int) q] at he
    change d + 2 * bits ds + c = 2 * (q * scale ds) at he
    let next := q * scale ds - bits ds
    have hstep : d + c = 2 * next := by dsimp [next]; omega
    have hn : l ≤ next ∧ next ≤ u := by omega
    have hnext : bits ds + next = q * scale ds := by dsimp [next]; omega
    have hb := ih htail next hn hnext
    simp only [List.length_cons, Int.natCast_succ, Int.mul_add, Int.mul_one, List.sum_cons]
    omega

theorem plusOneGap (ds : List Int) (hd : Bounded ds) (s : Int)
    (h : (ds.length : Int) ≤ s) :
    ds.sum * scale ds - bits ds ≠ s * scale ds + 1 := by
  intro he
  have heval : bits ds + 1 = (ds.sum - s) * scale ds := by
    rw [Int.sub_mul]
    omega
  have hb := (carry ds hd 1 (ds.sum-s) (by omega) heval).1
  omega

theorem minusOneGap (ds : List Int) (hd : Bounded ds) (s : Int)
    (h : (ds.length : Int) + 2 ≤ s) :
    ds.sum * scale ds - bits ds ≠ s * scale ds - 1 := by
  intro he
  have heval : bits ds + (-1) = (ds.sum - s) * scale ds := by
    rw [Int.sub_mul]
    omega
  have hb := carryRange ds hd (-1) 1 (-1) (ds.sum-s) (by omega) (by omega) (by omega) heval
  simp only [Int.one_mul] at hb
  omega

theorem incomingTwoGap (d : Int) (ds : List Int) (hd : Bounded (d :: ds)) :
    (d :: ds).sum * scale (d :: ds) - bits (d :: ds) ≠ -2 * scale (d :: ds) + 2 := by
  intro he
  have heval : bits (d :: ds) + 2 = ((d :: ds).sum + 2) * scale (d :: ds) := by
    rw [Int.add_mul, Int.neg_mul] at *
    omega
  let q := (d :: ds).sum + 2
  have hscale : scale (d :: ds) = 2 * scale ds := rfl
  change bits (d :: ds) + 2 = q * scale (d :: ds) at heval
  rw [hscale, ← Int.mul_left_comm (2 : Int) q] at heval
  change d + 2 * bits ds + 2 = 2 * (q * scale ds) at heval
  let next := q * scale ds - bits ds
  have hstep : d + 2 = 2 * next := by dsimp [next]; omega
  have hbound := hd d (by simp)
  have hn : 1 ≤ next ∧ next ≤ 2 := by omega
  have htail : Bounded ds := fun x hx => hd x (by simp [hx])
  have hnext : bits ds + next = q * scale ds := by dsimp [next]; omega
  have hb := carryRange ds htail 0 2 next q (by omega) (by omega) (by omega) hnext
  simp only [Int.zero_mul] at hb
  dsimp [q] at hb
  simp only [List.sum_cons] at hb
  omega

private theorem between_multiples (x z m a : Int) (hm : 0 < m)
    (he : x = z * m) (hlo : a * m < x) (hhi : x < (a + 1) * m) : False := by
  by_cases h : z ≤ a
  · have := Int.mul_le_mul_of_nonneg_right h (Int.le_of_lt hm)
    omega
  · have hab : a + 1 ≤ z := by omega
    have := Int.mul_le_mul_of_nonneg_right hab (Int.le_of_lt hm)
    omega

/-- For weights 2^n - 2^i, no nonzero relation has dot product divisible by
    (n+1)2^n. The equation uses the dot product in factored form. -/
theorem original (ds : List Int) (hd : Bounded ds) (z : Int)
    (he : ds.sum * scale ds - bits ds = z * (((ds.length : Int) + 1) * scale ds)) :
    Zero ds := by
  let m : Int := ds.length + 1
  let q := ds.sum - z*m
  have heval : bits ds + 0 = q * scale ds := by
    change ds.sum * scale ds - bits ds = z * (m * scale ds) at he
    dsimp [q]
    rw [Int.sub_mul, Int.mul_assoc]
    omega
  obtain ⟨hr, hz⟩ := carry ds hd 0 q (by omega) heval
  have hx : ds.sum + 0 - q = z*m := by dsimp [q]; omega
  have hm : 0 < m := by dsimp [m]; omega
  by_cases hzero : ds.sum + 0 - q = 0
  · exact hz hzero rfl
  · exfalso
    apply between_multiples _ z m 0 hm hx
    · simp only [Int.zero_mul]; omega
    · simp only [Int.zero_add, Int.one_mul]; dsimp only [m]; omega

/-- With k binary coordinates, append (k+2)2^k and use modulus
    (2k+3)2^k. All coefficients of a divisible relation vanish. -/
theorem kernelExtension (ds : List Int) (hd : Bounded ds) (d z : Int)
    (hb : -1 ≤ d ∧ d ≤ 2)
    (he : ds.sum * scale ds - bits ds + d * (((ds.length : Int) + 2) * scale ds)
          = z * ((2 * (ds.length : Int) + 3) * scale ds)) :
    Zero ds ∧ d = 0 := by
  let k : Int := ds.length
  let m : Int := 2*k+3
  let h : Int := k+2
  let q := ds.sum + d*h - z*m
  have heval : bits ds + 0 = q * scale ds := by
    change ds.sum * scale ds - bits ds + d * (h * scale ds) = z * (m * scale ds) at he
    dsimp [q]
    rw [Int.sub_mul, Int.add_mul, Int.mul_assoc, Int.mul_assoc]
    omega
  obtain ⟨hr, hz⟩ := carry ds hd 0 q (by omega) heval
  let r := ds.sum + 0 - q
  have hr' : 0 ≤ r ∧ r ≤ k := hr
  have hx : r + d*h = z*m := by dsimp [r, q]; omega
  have hk : 0 ≤ k := by dsimp [k]; omega
  have hm : 0 < m := by dsimp [m]; omega
  have casesD : d = -1 ∨ d = 0 ∨ d = 1 ∨ d = 2 := by omega
  rcases casesD with hd' | hd' | hd' | hd' <;> subst d
  · exfalso
    apply between_multiples _ z m (-1) hm hx
    · simp [m, h]; omega
    · simp [h]; omega
  · by_cases hzero : r = 0
    · exact ⟨hz hzero rfl, rfl⟩
    · exfalso
      simp only [Int.zero_mul, Int.add_zero] at hx
      apply between_multiples _ z m 0 hm hx
      · simp only [Int.zero_mul]; omega
      · simp only [Int.zero_add, Int.one_mul]; dsimp only [m]; omega
  · exfalso
    apply between_multiples _ z m 0 hm hx
    · simp [h]; omega
    · simp [m, h]; omega
  · exfalso
    apply between_multiples _ z m 1 hm hx
    · simp [m, h]; omega
    · simp [m, h]; omega

/-- The factored dot product for low weights Q - 2^i and high weights Q + L2^j,
    where L = (k+r-1)Q + 1, has no nonzero multiple of Q + L·2^r. -/
theorem twoBlocks (ds es : List Int) (hd : Bounded ds) (he : Bounded es) (z : Int)
    (h : let Q := scale ds
         let R := scale es
         let n : Int := (ds.length : Int) + (es.length : Int)
         let L := (n-1)*Q+1
         ds.sum * Q - bits ds + es.sum * Q + L * bits es = z * (Q + L*R)) :
    Zero ds ∧ Zero es := by
  let Q := scale ds
  let R := scale es
  let n : Int := (ds.length : Int) + (es.length : Int)
  let L := (n-1)*Q+1
  let a := z*R - bits es
  let p := ds.sum+es.sum-z-(n-1)*a
  change ds.sum * Q - bits ds + es.sum * Q + L * bits es = z * (Q + L*R) at h
  have hrel : (ds.sum+es.sum-z)*Q - bits ds = L*a := by
    dsimp only [a]
    rw [Int.mul_sub, Int.sub_mul, Int.add_mul, Int.mul_left_comm L z]
    rw [Int.mul_add] at h
    omega
  have hLA : L*a = ((n-1)*a)*Q+a := by
    dsimp only [L]
    rw [Int.add_mul, Int.one_mul, Int.mul_right_comm (n-1) Q a]
  have hlow : bits ds + a = p * scale ds := by
    change bits ds + a = p * Q
    dsimp only [p]
    rw [Int.sub_mul]
    omega
  have hhigh : bits es + a = z * scale es := by
    dsimp only [a, R]
    omega
  have hsum : (ds.sum+a-p) + (es.sum+a-z) =
      a*(ds.length : Int) + a*(es.length : Int) + a := by
    dsimp only [p]
    rw [Int.sub_mul, Int.one_mul, Int.mul_comm n a]
    dsimp only [n]
    rw [Int.mul_add]
    omega
  by_cases ha : a = 0
  · obtain ⟨hl, hdl⟩ := carry ds hd a p (by omega) hlow
    obtain ⟨hh, heh⟩ := carry es he a z (by omega) hhigh
    simp only [ha, Int.zero_mul, Int.add_zero] at hsum
    exact ⟨hdl (by omega) ha, heh (by omega) ha⟩
  · exfalso
    by_cases hp : 0 < a
    · have hl := (carryRange ds hd 0 a a p (by omega) (by omega) (by omega) hlow).2
      have hh := (carryRange es he 0 a a z (by omega) (by omega) (by omega) hhigh).2
      omega
    · have hl := (carryRange ds hd a 1 a p (by omega) (by omega) (by omega) hlow).1
      have hh := (carryRange es he a 1 a z (by omega) (by omega) (by omega) hhigh).1
      omega

#print axioms original
#print axioms kernelExtension
#print axioms plusOneGap
#print axioms minusOneGap
#print axioms incomingTwoGap
#print axioms twoBlocks

end Phase3Cyclic
