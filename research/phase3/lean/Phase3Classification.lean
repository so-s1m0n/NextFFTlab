import Mathlib.GroupTheory.QuotientGroup.Finite
import Mathlib.GroupTheory.OrderOfElement
import Mathlib.Data.ZMod.Basic
import Mathlib.Data.Finset.Powerset
import Mathlib.Algebra.BigOperators.Fin
import Mathlib.Tactic.Abel
import Phase3Abelian

open Phase3Abelian

namespace Phase3Classification

variable {G : Type} [AddCommGroup G]

def eval : List G → List Int → G
  | w::ws, d::ds => d • w + eval ws ds
  | _, _ => 0

def Valid (ws : List G) : Prop :=
  ∀ ds, ds.length = ws.length → Bounded ds → eval ws ds = 0 → Zero ds

theorem eval_zip (ws : List G) (a b : Int) (xs ys : List Int) (hlen : xs.length = ys.length) :
    eval ws (List.zipWith (fun x y => a*x+b*y) xs ys) =
      a • eval ws xs + b • eval ws ys := by
  -- Equal lengths are needed when the weight list extends past the shorter input.
  induction ws generalizing xs ys with
  | nil => simp [eval]
  | cons w ws ih =>
    cases xs with
    | nil => cases ys <;> simp_all [eval]
    | cons x xs =>
      cases ys with
      | nil => simp at hlen
      | cons y ys =>
        simp only [List.length_cons, Nat.add_right_cancel_iff] at hlen
        simp only [List.zipWith_cons_cons, eval]
        rw [ih _ _ hlen, add_zsmul, mul_zsmul, mul_zsmul, zsmul_add, zsmul_add]
        abel

private theorem binary_length {n : Nat} {ds : List Int} (h : ds ∈ binary n) :
    ds.length = n := by
  induction n generalizing ds with
  | zero => simp [binary] at h; simp [h]
  | succ n ih =>
    simp only [binary, List.mem_append,List.mem_map] at h
    rcases h with ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩ <;> simp [ih hu]

private theorem chain_length {n : Nat} {ds : List Int} (h : ds ∈ chain n) :
    ds.length = n := by
  induction n generalizing ds with
  | zero => simp [chain] at h; simp [h]
  | succ n ih =>
    simp only [chain, List.mem_append,List.mem_map] at h
    rcases h with ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩
    · simp [binary_length hu]
    · simp [ih hu]
    · simp [ih hu]

private theorem binary_values {n : Nat} {ds : List Int} (h : ds ∈ binary n) :
    ∀ d ∈ ds, d = 0 ∨ d = 1 := by
  induction n generalizing ds with
  | zero => simp [binary] at h; simp [h]
  | succ n ih =>
    simp only [binary, List.mem_append,List.mem_map] at h
    rcases h with ⟨u, hu, rfl⟩ | ⟨u, hu, rfl⟩
    all_goals
      intro d hd
      rcases List.mem_cons.mp hd with e | e
      · simp [e]
      · exact ih hu d e

private theorem binary_zero (n : Nat) : List.replicate n (0:Int) ∈ binary n := by
  induction n with
  | zero => simp [binary]
  | succ n ih => simp only [binary,List.replicate_succ,List.mem_append,List.mem_map]
                 exact Or.inl ⟨_, ih, rfl⟩

private theorem eval_zeros (ws : List G) (n : Nat) : eval ws (List.replicate n 0) = 0 := by
  induction ws generalizing n with
  | nil => simp [eval]
  | cons w ws ih => cases n <;> simp [eval, List.replicate_succ, ih]

private theorem binary_zip_zero {xs ys : List Int} (hlen : xs.length = ys.length)
    (hx : ∀ d ∈ xs, d = 0 ∨ d = 1) (hy : ∀ d ∈ ys, d = 0 ∨ d = 1)
    (hz : Zero (List.zipWith (fun x y : Int => 2*x + (-1)*y) xs ys)) : Zero xs := by
  induction xs generalizing ys with
  | nil => simp [Phase3Abelian.Zero]
  | cons x xs ih =>
    cases ys with
    | nil => simp at hlen
    | cons y ys =>
      have h := hz (2*x + (-1)*y) (by simp)
      have h0 : x = 0 := by
        have := hx x (by simp)
        have := hy y (by simp)
        omega
      have ht := ih (by simpa using hlen) (fun d hd => hx d (List.mem_cons_of_mem _ hd))
        (fun d hd => hy d (List.mem_cons_of_mem _ hd))
        (fun d hd => hz d (List.mem_cons_of_mem _ hd))
      intro d hd
      rcases List.mem_cons.mp hd with e | e
      · simpa [e] using h0
      · exact ht d e

private theorem eval_zero_of_zero (ws : List G) {ds : List Int} (h : Zero ds) :
    eval ws ds = 0 := by
  induction ws generalizing ds with
  | nil => simp [eval]
  | cons w ws ih =>
    cases ds with
    | nil => rfl
    | cons d ds =>
      have h0 := h d (by simp)
      have ht := ih (ds:=ds) (fun x hx => h x (List.mem_cons_of_mem _ hx))
      simp [eval, h0, ht]

private theorem tailValid {w : G} {ws : List G} (h : Valid (w::ws)) : Valid ws := by
  intro ds hl hb he
  have hh := h (0::ds) (by simp [hl]) (by
    intro d hd
    rcases List.mem_cons.mp hd with e | e
    · omega
    · exact hb d e) (by simpa [eval] using he)
  exact fun d hd => hh d (by simp [hd])

private theorem evaluate_perm {w v : List G} (p : w.Perm v) (ds : List Int)
    (h : ds.length = v.length) : ∃ xs, ds.Perm xs ∧ eval w xs = eval v ds := by
  induction p generalizing ds with
  | nil => exact ⟨ds, .refl _, rfl⟩
  | cons x p ih =>
    cases ds with
    | nil => simp at h
    | cons d ds =>
      obtain ⟨es, hp, he⟩ := ih ds (by simpa using h)
      exact ⟨d::es, hp.cons _, by simp [eval, he]⟩
  | swap x y ws =>
    cases ds with
    | nil => simp at h
    | cons d ds =>
      cases ds with
      | nil => simp at h
      | cons e ds => exact ⟨e::d::ds, .swap _ _ _, by simp [eval, add_left_comm]⟩
  | trans p q ihp ihq =>
    obtain ⟨es, he, hev⟩ := ihq ds h
    obtain ⟨xs, hx, hxv⟩ := ihp es (he.length_eq.symm.trans (h.trans q.length_eq.symm))
    exact ⟨xs, he.trans hx, hxv.trans hev⟩

theorem valid_perm {w v : List G} (p : w.Perm v) (h : Valid w) : Valid v := by
  intro ds hl hb he
  obtain ⟨es, hp, hval⟩ := evaluate_perm p ds hl
  have hz := h es (hp.length_eq.symm.trans (hl.trans p.length_eq.symm))
    (fun d hd => hb d (hp.mem_iff.mpr hd)) (hval.trans he)
  exact fun d hd => hz d (hp.mem_iff.mp hd)

private theorem chain_inj {ws : List G} (hv : Valid ws) :
    ∀ xs ∈ chain ws.length, ∀ ys ∈ chain ws.length, eval ws xs = eval ws ys → xs = ys := by
  have core : ∀ xs ∈ chain ws.length, ∀ ys ∈ chain ws.length,
      Diff xs ys → eval ws xs = eval ws ys → xs = ys := by
    intro xs hx ys hy hd he
    have hl := chain_length hx
    have hr := chain_length hy
    have hz : eval ws (List.zipWith (·-·) xs ys) = 0 := by
      have e := eval_zip ws 1 (-1) xs ys (hl.trans hr.symm)
      simpa [sub_eq_add_neg, he] using e
    exact diff_zero_eq hd (hv _ (by simp [hl,hr]) (diff_bounded hd) hz)
  intro xs hx ys hy he
  rcases both_orientations _ hx hy with hh | hh
  · exact core xs hx ys hy hh he
  · exact (core ys hy xs hx hh he.symm).symm

private theorem chain_covers [Fintype G] {ws : List G} (n : Nat) (hl : ws.length = n+1)
    (hv : Valid ws) (hcard : Fintype.card G = (n+3)*2^n) :
    ∀ a : G, ∃ ds ∈ chain ws.length, eval ws ds = a := by
  classical
  let qs := (chain ws.length).map (eval ws)
  have hq : qs.Nodup := nodup_map_of_separates _ _ (nd_chain _) (chain_inj hv)
  have hnum : qs.toFinset.card = Fintype.card G := by
    rw [List.toFinset_card_of_nodup hq, hcard]
    simp [qs, hl, len_chain]
  have hall := (Finset.card_eq_iff_eq_univ _).mp hnum
  intro a
  have ha : a ∈ qs := by
    apply List.mem_toFinset.mp
    rw [hall]
    exact Finset.mem_univ _
  exact List.mem_map.mp ha

private theorem binary_zip_bounded {xs ys : List Int}
    (hx : ∀ d ∈ xs, d = 0 ∨ d = 1) (hy : ∀ d ∈ ys, d = 0 ∨ d = 1) :
    Bounded (List.zipWith (fun x y : Int => 2*x+(-1)*y) xs ys) := by
  induction xs generalizing ys with
  | nil => simp [Bounded]
  | cons x xs ih =>
    cases ys with
    | nil => simp [Bounded]
    | cons y ys =>
      intro d hd
      rcases List.mem_cons.mp hd with e | e
      · have := hx x (by simp)
        have := hy y (by simp)
        change d = 2*x+(-1)*y at e
        omega
      · exact ih (fun a ha => hx a (List.mem_cons_of_mem _ ha))
          (fun b hb => hy b (List.mem_cons_of_mem _ hb)) d e

private theorem no_period {ws : List G} (hv : Valid ws) (g : G)
    (shift : ∀ ds ∈ binary ws.length,
      ∃ es ∈ binary ws.length, eval ws ds + g = eval ws es) : g = 0 := by
  obtain ⟨u, hu, he⟩ := shift _ (binary_zero ws.length)
  rw [eval_zeros, zero_add] at he
  obtain ⟨v, hv', hs⟩ := shift u hu
  have hlen := (binary_length hu).trans (binary_length hv').symm
  let cs := List.zipWith (fun x y : Int => 2*x+(-1)*y) u v
  have hb : Bounded cs := binary_zip_bounded (binary_values hu) (binary_values hv')
  have hc : eval ws cs = 0 := by
    have hh : g+g = eval ws v := by simpa [← he] using hs
    rw [show cs = _ by rfl, eval_zip _ _ _ _ _ hlen, neg_one_zsmul, two_zsmul, ← he, hh]
    simp
  have hz := hv cs (by simp [cs, binary_length hu, binary_length hv']) hb hc
  exact he.trans (eval_zero_of_zero ws
    (binary_zip_zero hlen (binary_values hu) (binary_values hv') hz))

private theorem binary_head {n : Nat} {x : Int} {ds : List Int} :
    x::ds ∈ binary (n+1) ↔ (x=0 ∨ x=1) ∧ ds ∈ binary n := by
  simp [binary, List.mem_map]
  aesop

private theorem chain_head {n : Nat} {x : Int} {ds : List Int} :
    x::ds ∈ chain (n+1) ↔ (x=0 ∧ ds ∈ binary n) ∨
      (x=1 ∨ x=2) ∧ ds ∈ chain n := by
  simp [chain, List.mem_map]
  aesop

private theorem swap_except {n : Nat} {x y : Int} {ds : List Int}
    (h : x::y::ds ∈ chain (n+2)) :
    y::x::ds ∈ chain (n+2) ∨ (x=2 ∧ y=0 ∧ ds ∈ binary n) := by
  simp only [chain_head,binary_head] at h ⊢
  aesop

/-- Equality forces two doubled generators to coincide, by exchanging the
    first two entries and applying the aperiodicity of the binary tail. -/
theorem first_doubles [Fintype G] (a b : G) (ws : List G)
    (hv : Valid (a::b::ws))
    (hcard : Fintype.card G = (ws.length+4)*2^(ws.length+1)) :
    (2:Int) • a = (2:Int) • b := by
  let k := ws.length
  have hswap : Valid (b::a::ws) := valid_perm (.swap b a ws) hv
  have cover := chain_covers (k+1) (ws:=b::a::ws) (by simp [k, Nat.add_comm, Nat.add_assoc])
    hswap (by simpa [k, Nat.add_assoc] using hcard)
  let g : G := (2:Int) • a - (2:Int) • b
  have hzero := no_period (tailValid (tailValid hv)) g (by
    intro d hd
    have hd' : (2:Int)::0::d ∈ chain (a::b::ws).length := by
      change (2:Int)::0::d ∈ chain (k+2)
      simp [chain_head, hd, k]
    obtain ⟨e, hm, he⟩ := cover ((2:Int) • a + eval ws d)
    have hl := chain_length hm
    cases e with
    | nil => simp at hl
    | cons x e =>
      cases e with
      | nil => simp at hl
      | cons y e =>
        change x::y::e ∈ chain (k+2) at hm
        rcases swap_except hm with hp | ⟨rfl,rfl,hbin⟩
        · have hsame : eval (a::b::ws) (y::x::e) = eval (a::b::ws) (2::0::d) := by
            simpa [eval, add_comm, add_left_comm, add_assoc] using he
          have hlist := chain_inj hv _ hp _ hd' hsame
          have hx : x = 0 := (List.cons.inj (List.cons.inj hlist).2).1
          have hy : y = 2 := (List.cons.inj hlist).1
          subst x; subst y
          simp [chain_head, binary_head] at hm
        · refine ⟨e, hbin, ?_⟩
          simp [eval] at he
          dsimp only [g]
          calc eval ws d + ((2:Int) • a - (2:Int) • b) =
                ((2:Int) • a + eval ws d) - (2:Int) • b := by abel
            _ = eval ws e := by rw [← he]; abel)
  exact sub_eq_zero.mp hzero

theorem all_doubles [Fintype G] (ws : List G) (n : Nat)
    (hlen : ws.length = n+2) (hv : Valid ws)
    (hcard : Fintype.card G = (n+4)*2^(n+1))
    (a b : G) (ha : a ∈ ws) (hb : b ∈ ws) : (2:Int) • a = (2:Int) • b := by
  classical
  by_cases eq : a=b
  · rw [eq]
  · have pa := List.perm_cons_erase ha
    have hb' : b ∈ ws.erase a := by simpa [List.mem_erase_of_ne (Ne.symm eq)] using hb
    have pb := List.perm_cons_erase hb'
    have p := pa.trans (pb.cons a)
    have h := p.length_eq
    simp [hlen] at h
    have hc : Fintype.card G = ((ws.erase a).erase b).length.add 4 *
        2^(((ws.erase a).erase b).length+1) := by rw [← h, hcard]
    exact first_doubles a b ((ws.erase a).erase b) (valid_perm p hv) hc

inductive Lift : List Int → List Int → Prop
  | nil : Lift [] []
  | cons {d b ds bs} : (d = -b ∨ d = 2-b) → Lift ds bs → Lift (d::ds) (b::bs)

private theorem lift_length {ds bs : List Int} (h : Lift ds bs) :
    ds.length = bs.length := by
  induction h <;> simp_all

private theorem lift_interval (bs : List Int) (s : Int)
    (lo : -1-bs.sum ≤ s) (hi : s ≤ 2+2*(bs.length:Int)-bs.sum) :
    ∃ a : Int, ∃ ds : List Int, -1 ≤ a ∧ a ≤ 2 ∧ Lift ds bs ∧ a+ds.sum=s := by
  induction bs generalizing s with
  | nil => exact ⟨s,[],by simpa using lo,by simpa using hi,.nil,by simp⟩
  | cons b bs ih =>
    have choice : (-1-bs.sum ≤ s+b ∧ s+b ≤ 2+2*(bs.length:Int)-bs.sum) ∨
        (-1-bs.sum ≤ s+b-2 ∧ s+b-2 ≤ 2+2*(bs.length:Int)-bs.sum) := by
      simp only [List.length_cons, Nat.cast_succ, List.sum_cons] at lo hi
      omega
    rcases choice with ⟨hl,hh⟩ | ⟨hl,hh⟩
    · obtain ⟨a,ds,ha,hA,hd,he⟩ := ih _ hl hh
      exact ⟨a,(-b)::ds,ha,hA,.cons (Or.inl rfl) hd,by simp only [List.sum_cons]; omega⟩
    · obtain ⟨a,ds,ha,hA,hd,he⟩ := ih _ hl hh
      exact ⟨a,(2-b)::ds,ha,hA,.cons (Or.inr rfl) hd,by simp only [List.sum_cons]; omega⟩

private theorem lift_bound {ds bs : List Int} (h : Lift ds bs)
    (hb : ∀ x ∈ bs, x=0 ∨ x=1) : Bounded ds := by
  induction h with
  | nil => simp [Bounded]
  | @cons d b ds bs hd ht ih =>
    intro x hx
    rcases List.mem_cons.mp hx with hx | hx
    · have := hb b (by simp)
      omega
    · exact ih (fun x hx => hb x (List.mem_cons_of_mem _ hx)) x hx

private theorem lift_zero {ds bs : List Int} (h : Lift ds bs)
    (hz : Phase3Abelian.Zero ds) (hb : ∀ x ∈ bs, x=0 ∨ x=1) : Phase3Abelian.Zero bs := by
  induction h with
  | nil => simp [Phase3Abelian.Zero]
  | @cons d b ds bs hd ht ih =>
    intro x hx
    rcases List.mem_cons.mp hx with hx | hx
    · have := hz d (by simp)
      have := hb b (by simp)
      omega
    · exact ih (fun x hx => hz x (List.mem_cons_of_mem _ hx))
        (fun x hx => hb x (List.mem_cons_of_mem _ hx)) x hx

def deviations (a : G) (ws : List G) : List G := ws.map (fun w => w-a)

def Doubled (a : G) (ws : List G) : Prop :=
  ∀ w ∈ ws, (2:Int) • (w-a) = 0

private theorem mod2_smul (g : G) (hg : (2:Int) • g=0) (d : Int) :
    d • g = (d%2) • g := by
  have he : d%2 + (d/2)*2 = d := by
    have := Int.emod_add_ediv d 2
    omega
  calc d • g = (d%2 + (d/2)*2) • g := congrArg (· • g) he.symm
    _ = (d%2) • g := by rw [add_zsmul,mul_zsmul,hg,smul_zero,add_zero]

private theorem lift_eval (ws : List G) (a : G) {ds bs : List Int}
    (h : Lift ds bs) (hlen : bs.length=ws.length)
    (hh : Doubled a ws) (hb : ∀ x ∈ bs, x=0 ∨ x=1) :
    eval ws ds = ds.sum • a + eval (deviations a ws) bs := by
  induction h generalizing ws with
  | nil => simp [eval]
  | @cons d b ds bs hd ht ih =>
    cases ws with
    | nil => simp at hlen
    | cons w ws =>
      have htwo := hh w (by simp)
      have ht' := ih ws (by simpa using hlen) (fun x hx => hh x (List.mem_cons_of_mem _ hx))
        (fun x hx => hb x (List.mem_cons_of_mem _ hx))
      have hp : d%2=b := by have := hb b (by simp); omega
      have hdw : d • (w-a) = b • (w-a) := by rw [mod2_smul _ htwo, hp]
      simp only [eval,deviations,List.map_cons,List.sum_cons,add_zsmul] at *
      rw [ht']
      have hw : d • w = d • a + b • (w-a) := by
        rw [← hdw, zsmul_sub]
        abel
      rw [hw]
      abel

private theorem sum_bits {bs : List Int} (hb : ∀ x ∈ bs, x=0 ∨ x=1) :
    0 ≤ bs.sum ∧ bs.sum ≤ (bs.length:Int) := by
  induction bs with
  | nil => simp
  | cons b bs ih =>
    have h := hb b (by simp)
    have t := ih (fun x hx => hb x (List.mem_cons_of_mem _ hx))
    simp only [List.sum_cons,List.length_cons,Nat.cast_succ]
    omega

private theorem all_one_of_sum {bs : List Int} (hb : ∀ x ∈ bs, x=0 ∨ x=1)
    (hs : bs.sum=(bs.length:Int)) : bs=List.replicate bs.length 1 := by
  induction bs with
  | nil => rfl
  | cons b bs ih =>
    have h := hb b (by simp)
    have hb' := fun x hx => hb x (List.mem_cons_of_mem _ hx)
    have ht := sum_bits hb'
    simp only [List.sum_cons,List.length_cons,Nat.cast_succ] at hs
    have h1 : b=1 := by omega
    simp only [List.length_cons,List.replicate_succ,h1]
    rw [ih hb' (by omega)]
    simp

private theorem sum_zero {ds : List Int} (h : Phase3Abelian.Zero ds) : ds.sum=0 := by
  induction ds with
  | nil => rfl
  | cons x xs ih =>
    have hx := h x (by simp)
    simp only [List.sum_cons,hx,zero_add]
    exact ih (fun y hy => h y (List.mem_cons_of_mem _ hy))

/-- The rank interval realized by bounded coefficients of a given parity. -/
theorem rank_interval {a : G} {ws : List G} (hv : Valid (a::ws)) (hh : Doubled a ws)
    (s : Int) (bs : List Int) (hb : bs ∈ binary ws.length)
    (lo : -1-bs.sum ≤ s) (hi : s ≤ 2+2*(bs.length:Int)-bs.sum)
    (he : s • a + eval (deviations a ws) bs = 0) :
    s=0 ∧ Phase3Abelian.Zero bs := by
  obtain ⟨d,ds,hd,hD,ht,hs⟩ := lift_interval bs s lo hi
  have hlen := binary_length hb
  have hval := lift_eval ws a ht hlen hh (binary_values hb)
  have hz := hv (d::ds) (by simp [lift_length ht,hlen]) (by
    intro x hx
    rcases List.mem_cons.mp hx with e | e
    · omega
    · exact lift_bound ht (binary_values hb) x e) (by
    rw [eval,hval,← add_assoc,← add_zsmul,hs]
    exact he)
  have hd0 := hz d (by simp)
  have ht0 : Phase3Abelian.Zero ds := fun x hx => hz x (List.mem_cons_of_mem _ hx)
  have hsum := sum_zero ht0
  exact ⟨by omega, lift_zero ht ht0 (binary_values hb)⟩

def bitSet (n : Nat) : Finset (List Int) := (binary n).toFinset

private theorem binary_of_values (ds : List Int) (h : ∀ x ∈ ds,x=0∨x=1) :
    ds ∈ binary ds.length := by
  induction ds with
  | nil => simp [binary]
  | cons d ds ih =>
    rw [List.length_cons,binary_head]
    exact ⟨h d (by simp),ih (fun x hx => h x (List.mem_cons_of_mem _ hx))⟩

private theorem eval_mod2 (hs : List G) (ds : List Int) (h : ∀ w ∈ hs,(2:Int) • w=0) :
    eval hs (ds.map (·%2)) = eval hs ds := by
  induction hs generalizing ds with
  | nil => simp [eval]
  | cons w hs ih =>
    cases ds with
    | nil => rfl
    | cons d ds =>
      simp only [List.map_cons,eval]
      rw [← mod2_smul w (h w (by simp)) d,ih _ (fun x hx => h x (List.mem_cons_of_mem _ hx))]

private theorem doubled_eval (hs : List G) (ds : List Int) (h : ∀ w ∈ hs,(2:Int) • w=0) :
    (2:Int) • eval hs ds = 0 := by
  induction hs generalizing ds with
  | nil => simp [eval]
  | cons w hs ih =>
    cases ds with
    | nil => simp [eval]
    | cons d ds =>
      have hw : (2:Int) • (d • w) = d • ((2:Int) • w) := by
        rw [← mul_zsmul,← mul_zsmul,Int.mul_comm]
      simp only [eval,zsmul_add,hw,h w (by simp),smul_zero,zero_add]
      exact ih _ (fun x hx => h x (List.mem_cons_of_mem _ hx))

private theorem doubled_deviations {a : G} {ws : List G} (hh : Doubled a ws) :
    ∀ w ∈ deviations a ws,(2:Int) • w=0 := by
  intro w hw
  obtain ⟨x,hx,rfl⟩ := List.mem_map.mp hw
  exact hh x hx

private theorem equal_binary_of_zero_delta {xs ys : List Int} (hl : xs.length=ys.length)
    (hx : ∀ d ∈ xs,d=0∨d=1) (hy : ∀ d ∈ ys,d=0∨d=1)
    (hz : Phase3Abelian.Zero ((List.zipWith (·-·) xs ys).map (·%2))) : xs=ys := by
  induction xs generalizing ys with
  | nil => cases ys <;> simp_all
  | cons x xs ih =>
    cases ys with
    | nil => simp at hl
    | cons y ys =>
      have e := hz ((x-y)%2) (by simp)
      have hxy : x=y := by have := hx x (by simp); have := hy y (by simp); omega
      have ht := ih (by simpa using hl) (fun d hd => hx d (List.mem_cons_of_mem _ hd))
        (fun d hd => hy d (List.mem_cons_of_mem _ hd))
        (fun d hd => hz d (List.mem_cons_of_mem _ hd))
      rw [hxy,ht]

def normal (a : G) (ws : List G) (z : Fin (ws.length+3) × ↥(bitSet ws.length)) : G :=
  (z.1.val:Int) • a + eval (deviations a ws) z.2.val

private theorem normal_ordered {a : G} {ws : List G} (hv : Valid (a::ws)) (hh : Doubled a ws)
    (u v : Fin (ws.length+3) × ↥(bitSet ws.length)) (he : normal a ws u=normal a ws v)
    (h : v.1.val ≤ u.1.val) : u=v := by
  let x := u.2.val
  let y := v.2.val
  have hx : x ∈ binary ws.length := List.mem_toFinset.mp u.2.property
  have hy : y ∈ binary ws.length := List.mem_toFinset.mp v.2.property
  let s : Int := (u.1.val:Int)-(v.1.val:Int)
  let ds := (List.zipWith (·-·) x y).map (·%2)
  have hl : ds.length=ws.length := by simp [ds,binary_length hx,binary_length hy]
  have hb : ds ∈ binary ws.length := by
    rw [← hl]
    apply binary_of_values
    intro d hd
    obtain ⟨e,_,rfl⟩ := List.mem_map.mp hd
    omega
  have ht := sum_bits (binary_values hb)
  have hval : eval (deviations a ws) ds = eval (deviations a ws) x-eval (deviations a ws) y := by
    rw [show ds = _ by rfl,eval_mod2 _ _ (doubled_deviations hh)]
    simpa [sub_eq_add_neg] using
      (eval_zip (deviations a ws) 1 (-1) x y ((binary_length hx).trans (binary_length hy).symm))
  have eq : s • a + eval (deviations a ws) ds=0 := by
    rw [hval,show s = _ by rfl,sub_zsmul]
    have h0 : normal a ws u-normal a ws v=0 := sub_eq_zero.mpr he
    unfold normal at h0
    change ((u.1.val:Int) • a+eval (deviations a ws) x) -
      ((v.1.val:Int) • a+eval (deviations a ws) y)=0 at h0
    convert h0 using 1 <;> abel
  have hu := u.1.isLt
  have ⟨hr,hz⟩ := rank_interval hv hh s ds hb (by dsimp only [s]; omega)
    (by dsimp only [s]; omega) eq
  have hbEq := equal_binary_of_zero_delta ((binary_length hx).trans (binary_length hy).symm)
    (binary_values hx) (binary_values hy) hz
  apply Prod.ext
  · apply Fin.ext
    dsimp only [s] at hr
    omega
  · exact Subtype.ext hbEq

theorem normal_injective {a : G} {ws : List G} (hv : Valid (a::ws)) (hh : Doubled a ws) :
    Function.Injective (normal a ws) := by
  intro u v h
  rcases le_total u.1.val v.1.val with hle | hle
  · exact (normal_ordered hv hh v u h.symm hle).symm
  · exact normal_ordered hv hh u v h hle

theorem normal_surjective [Fintype G] {a : G} {ws : List G}
    (hv : Valid (a::ws)) (hh : Doubled a ws)
    (hc : Fintype.card G=(ws.length+3)*2^ws.length) :
    Function.Surjective (normal a ws) := by
  apply ((Fintype.bijective_iff_injective_and_card _).mpr ⟨normal_injective hv hh,?_⟩).2
  rw [Fintype.card_prod,Fintype.card_fin,Fintype.card_coe,hc]
  simp [bitSet,List.toFinset_card_of_nodup (nd_binary _),len_binary]

/-- At equality the first positive return of the distinguished generator to
    the binary subgroup is the sum of all the deviations. -/
theorem period_relation [Fintype G] {a : G} {ws : List G}
    (hv : Valid (a::ws)) (hh : Doubled a ws)
    (hc : Fintype.card G=(ws.length+3)*2^ws.length) :
    ((ws.length:Int)+3) • a = eval (deviations a ws) (List.replicate ws.length 1) := by
  let t : Int := (ws.length:Int)+3
  obtain ⟨v,he⟩ := normal_surjective hv hh hc (t • a)
  let bs := v.2.val
  let s : Int := t-(v.1.val:Int)
  have hb : bs ∈ binary ws.length := List.mem_toFinset.mp v.2.property
  have hl := binary_length hb
  obtain ⟨hsum0, hsumN⟩ := sum_bits (binary_values hb)
  have hr := v.1.isLt
  change (v.1.val:Int) • a + eval (deviations a ws) bs = t • a at he
  have ht0 := doubled_eval (deviations a ws) bs (doubled_deviations hh)
  have hrel : s • a + eval (deviations a ws) bs=0 := by
    rw [show s = t-(v.1.val:Int) by rfl,sub_zsmul,← he]
    rw [two_zsmul] at ht0
    convert ht0 using 1 <;> abel
  have hpos : 0<s := by dsimp only [s,t]; omega
  have hzero : v.1.val=0 := by
    by_contra hn
    exact (ne_of_gt hpos) (rank_interval hv hh s bs hb (by omega)
      (by dsimp only [s,t]; omega) hrel).1
  have hfull : bs.sum=(bs.length:Int) := by
    by_contra hn
    exact (ne_of_gt hpos) (rank_interval hv hh s bs hb (by omega)
      (by dsimp only [s,t]; omega) hrel).1
  have hall := all_one_of_sum (binary_values hb) hfull
  have hall' : bs=List.replicate ws.length 1 := hall.trans (by rw [hl])
  rw [hzero,Nat.cast_zero,zero_zsmul,zero_add,hall'] at he
  exact he.symm

private theorem eval_ones (ws : List G) : eval ws (List.replicate ws.length 1) = ws.sum := by
  induction ws with
  | nil => rfl
  | cons w ws ih => simp [eval,List.replicate_succ,ih]

private noncomputable def residue (m : Nat) (a : G) (h : (m:Int) • a=0) : ZMod m →+ G :=
  ZMod.lift m ⟨{toFun := (· • a), map_zero' := zero_zsmul _,
                map_add' := fun _ _ => add_zsmul _ _ _},h⟩

@[simp] private theorem residue_int (m : Nat) (a : G) (h : (m:Int) • a=0) (z : Int) :
    residue m a h (z:ZMod m) = z • a := ZMod.lift_coe _ _ _

@[simp] private theorem residue_one (m : Nat) (a : G) (h : (m:Int) • a=0) :
    residue m a h 1 = a := by simpa using residue_int m a h 1

private noncomputable def standardHom (m : Nat) (a : G) (ws : List G)
    (ha : (m:Int) • a=0) (hh : Doubled a ws) :
    (ZMod m × (Fin ws.length → ZMod 2)) →+ G where
  toFun z := residue m a ha z.1 + ∑ i, residue 2 (ws.get i-a) (hh _ (List.get_mem _ _)) (z.2 i)
  map_zero' := by simp
  map_add' z q := by
    simp only [Prod.fst_add,Prod.snd_add,Pi.add_apply,map_add,Finset.sum_add_distrib]
    abel

private theorem standard_first (m : Nat) (a : G) (ws : List G)
    (ha : (m:Int) • a=0) (hh : Doubled a ws) :
    standardHom m a ws ha hh (1,0)=a := by
  change residue m a ha 1 + (∑ i : Fin ws.length,
    residue 2 (ws.get i-a) (hh _ (List.get_mem _ _)) 0) = a
  simp

private theorem standard_middle (m : Nat) (a : G) (ws : List G)
    (ha : (m:Int) • a=0) (hh : Doubled a ws) (i : Fin ws.length) :
    standardHom m a ws ha hh (1,Pi.single i 1)=ws.get i := by
  classical
  change residue m a ha 1 + (∑ j : Fin ws.length,
    residue 2 (ws.get j-a) (hh _ (List.get_mem _ _)) ((Pi.single i 1 : Fin ws.length → ZMod 2) j)) =
      ws.get i
  rw [Finset.sum_eq_single i]
  · simp
  · intro j _ hne
    simp [Pi.single_eq_of_ne hne]
  · simp

private theorem sum_deviations (a : G) (ws : List G) :
    (deviations a ws).sum=∑ i : Fin ws.length, (ws.get i-a) := by
  rw [← List.sum_ofFn]
  have h : (List.ofFn ws.get).map (fun w => w-a) = List.ofFn (fun i => ws.get i-a) :=
    List.map_ofFn ws.get (fun w => w-a)
  rw [List.ofFn_get] at h
  exact congrArg List.sum h

private theorem map_eval {D : Type} [AddCommGroup D] (f : D →+ G)
    (ws : List G) (ds : List Int) (hh : ∀ w ∈ ws,∃ z,f z=w) :
    ∃ z,f z=eval ws ds := by
  induction ws generalizing ds with
  | nil => exact ⟨0,by simp [eval]⟩
  | cons w ws ih =>
    cases ds with
    | nil => exact ⟨0,by simp [eval]⟩
    | cons d ds =>
      obtain ⟨x,hx⟩ := hh w (by simp)
      obtain ⟨y,hy⟩ := ih ds (fun z hz => hh z (List.mem_cons_of_mem _ hz))
      exact ⟨d • x+y,by simp [eval,hx,hy]⟩

/-- Full marked-group classification, with the final coordinate the sum
    of all the binary basis vectors. -/
theorem optimal_iso [Fintype G] (a b : G) (ws : List G)
    (hv : Valid (a::(ws++[b])))
    (hc : Fintype.card G=(ws.length+4)*2^(ws.length+1)) :
    ∃ e : (ZMod (2*(ws.length+4)) × (Fin ws.length → ZMod 2)) ≃+ G,
      e (1,0)=a ∧ (∀ i, e (1,Pi.single i 1)=ws.get i) ∧
      e (((ws.length:Int)+5 : Int),fun _ => 1)=b := by
  classical
  let k := ws.length
  let t : Int := (k:Int)+4
  let m : Nat := 2*(k+4)
  have hd : Doubled a (ws++[b]) := by
    intro w hw
    rw [zsmul_sub]
    exact sub_eq_zero.mpr (all_doubles (a::(ws++[b])) k (by simp [k,Nat.add_assoc])
      hv hc w a (by simp [hw]) (by simp))
  have hsub : Doubled a ws := fun w hw => hd w (by simp [hw])
  have ht := period_relation hv hd (by simpa [Nat.add_assoc] using hc)
  have hle : (deviations a (ws++[b])).length=(ws++[b]).length := by simp [deviations]
  have heval := eval_ones (deviations a (ws++[b]))
  rw [hle] at heval
  rw [heval] at ht
  have hperiod : t • a = (deviations a ws).sum+(b-a) := by
    simpa [k,t,Nat.cast_succ,add_assoc,deviations,List.map_append,List.sum_append] using ht
  have hsum2 : (2:Int) • (deviations a ws).sum = 0 := by
    rw [← eval_ones]
    exact doubled_eval _ _ (doubled_deviations hsub)
  have hb2 := hd b (by simp)
  have h2t : (m:Int) • a=0 := by
    change (((2*(k+4):Nat):Int)) • a=0
    rw [Nat.cast_mul,Nat.cast_add]
    change (2*t) • a=0
    rw [mul_zsmul,hperiod,zsmul_add,hsum2,hb2,add_zero]
  let f := standardHom m a ws h2t hsub
  have hf0 : f (1,0)=a := standard_first _ _ _ _ _
  have hfm (i : Fin ws.length) : f (1,Pi.single i 1)=ws.get i := standard_middle _ _ _ _ _ _
  have hfb : f (((k:Int)+5 : Int),fun _ => 1)=b := by
    change residue m a h2t (((k:Int)+5 : Int):ZMod m) +
      (∑ j : Fin ws.length,residue 2 (ws.get j-a) (hsub _ (List.get_mem _ _)) 1)=b
    simp only [residue_int,residue_one]
    rw [← sum_deviations, show (k:Int)+5=t+1 by dsimp [t]; omega,add_zsmul,one_zsmul,hperiod]
    rw [two_zsmul] at hsum2
    calc _ = b+((deviations a ws).sum+(deviations a ws).sum) := by abel
       _ = b := by simp [hsum2]
  have hfs : Function.Surjective f := by
    intro x
    obtain ⟨ds,_,he⟩ := chain_covers (k+1) (ws:=a::(ws++[b]))
      (by simp [k,Nat.add_assoc]) hv (by simpa [k,Nat.add_assoc] using hc) x
    rw [← he]
    apply map_eval
    intro w hw
    rcases List.mem_cons.mp hw with e | e
    · subst w; exact ⟨_,hf0⟩
    · rcases List.mem_append.mp e with h | h
      · obtain ⟨i,rfl⟩ := List.mem_iff_get.mp h
        exact ⟨_,hfm i⟩
      · simp only [List.mem_singleton] at h
        subst w; exact ⟨_,hfb⟩
  letI : NeZero m := ⟨by dsimp [m]; omega⟩
  have hnum : Fintype.card (ZMod m × (Fin ws.length → ZMod 2)) = Fintype.card G := by
    rw [Fintype.card_prod,Fintype.card_fun,ZMod.card,ZMod.card,Fintype.card_fin,hc]
    exact matchingOrder _
  let e := AddEquiv.ofBijective f ((Fintype.bijective_iff_surjective_and_card _).mpr ⟨hfs,hnum⟩)
  exact ⟨e,hf0,hfm,hfb⟩

theorem weights_determine_hom {K : Type} [AddCommGroup K] [Fintype G]
    (ws : List G) (n : Nat) (hl : ws.length=n+1) (hv : Valid ws)
    (hc : Fintype.card G=(n+3)*2^n) (f g : G →+ K)
    (agree : ∀ w ∈ ws, f w=g w) : f=g := by
  have same (ys : List G) (ds : List Int) (hh : ∀ y ∈ ys, f y=g y) :
      f (eval ys ds)=g (eval ys ds) := by
    induction ys generalizing ds with
    | nil => simp [eval]
    | cons y ys ih =>
      cases ds with
      | nil => simp [eval]
      | cons d ds =>
        simp only [eval,map_add,map_zsmul,hh y (by simp)]
        rw [ih _ (fun x hx => hh x (List.mem_cons_of_mem _ hx))]
  ext x
  obtain ⟨ds,_,rfl⟩ := chain_covers n hl hv hc x
  exact same _ _ agree

private theorem first_ne {a b : G} {ws : List G} (hv : Valid (a::b::ws)) : a≠b := by
  intro e
  have hz := hv (1::(-1)::List.replicate ws.length 0)
    (by simp) (by simp [Bounded,List.mem_replicate])
    (by simp [eval,e,eval_zeros])
  have := hz 1 (by simp)
  omega

private theorem at_most_two_doubles {m : Nat} [NeZero m] (a b c : ZMod m)
    (hab : a≠b) (hac : a≠c) (hbc : b≠c) (e : a+a=b+b) (e' : a+a=c+c) : False := by
  have h₁ : a.val≠b.val := fun h => hab (ZMod.val_injective m h)
  have h₂ : a.val≠c.val := fun h => hac (ZMod.val_injective m h)
  have h₃ : b.val≠c.val := fun h => hbc (ZMod.val_injective m h)
  have two (x : ZMod m) : ((x+x).val=x.val+x.val ∧ x.val+x.val<m) ∨
      ((x+x).val=x.val+x.val-m ∧ m≤x.val+x.val) := by
    by_cases h : x.val+x.val<m
    · exact Or.inl ⟨ZMod.val_add_of_lt h,h⟩
    · exact Or.inr ⟨ZMod.val_add_of_le (by omega),by omega⟩
  have aa := ZMod.val_lt a
  have bb := ZMod.val_lt b
  have cc := ZMod.val_lt c
  have ev := congrArg ZMod.val e
  have ew := congrArg ZMod.val e'
  change (a+a).val=(b+b).val at ev
  change (a+a).val=(c+c).val at ew
  rcases two a with ⟨u,hu⟩|⟨u,hu⟩ <;>
    rcases two b with ⟨v,hv⟩|⟨v,hv⟩ <;>
    rcases two c with ⟨w,hw⟩|⟨w,hw⟩ <;> omega

theorem no_cyclic_equality {m : Nat} [NeZero m] (a b c : ZMod m) (ws : List (ZMod m))
    (hv : Valid (a::b::c::ws))
    (hc : Fintype.card (ZMod m)=(ws.length+5)*2^(ws.length+2)) : False := by
  have hab := first_ne hv
  have hbc := first_ne (tailValid hv)
  have hac := first_ne (valid_perm ((List.Perm.swap c b ws).cons a) hv)
  have doubles := all_doubles (a::b::c::ws) (ws.length+1) (by simp [Nat.add_assoc])
    hv (by simpa [Nat.add_assoc] using hc)
  exact at_most_two_doubles a b c hab hac hbc
    (by simpa only [two_zsmul] using doubles a b (by simp) (by simp))
    (by simpa only [two_zsmul] using doubles a c (by simp) (by simp))

theorem optimal_unique_iso [Fintype G] (a b : G) (ws : List G)
    (hv : Valid (a::(ws++[b]))) (hc : Fintype.card G=(ws.length+4)*2^(ws.length+1)) :
    ∃! e : (ZMod (2*(ws.length+4)) × (Fin ws.length → ZMod 2)) ≃+ G,
      e (1,0)=a ∧ (∀ i, e (1,Pi.single i 1)=ws.get i) ∧
      e (((ws.length:Int)+5 : Int),fun _ => 1)=b := by
  obtain ⟨e,e0,em,eb⟩ := optimal_iso a b ws hv hc
  refine ⟨e,⟨e0,em,eb⟩,?_⟩
  rintro f ⟨f0,fm,fb⟩
  have h := weights_determine_hom (a::(ws++[b])) (ws.length+1) (by simp [Nat.add_assoc])
    hv (by simpa [Nat.add_assoc] using hc) f.symm.toAddMonoidHom e.symm.toAddMonoidHom (by
      intro w hw
      change f.symm w=e.symm w
      rcases List.mem_cons.mp hw with ha | ha
      · subst w
        calc f.symm a = (1,0) := by rw [← f0]; simp
          _ = e.symm a := by rw [← e0]; simp
      · rcases List.mem_append.mp ha with hm | hb
        · obtain ⟨i,rfl⟩ := List.mem_iff_get.mp hm
          calc f.symm (ws.get i) = (1,Pi.single i 1) := by rw [← fm i]; simp
            _ = e.symm (ws.get i) := by rw [← em i]; simp
        · simp only [List.mem_singleton] at hb
          subst w
          let last : ZMod (2*(ws.length+4)) × (Fin ws.length → ZMod 2) :=
            (((ws.length:Int)+5 : Int),fun _ => 1)
          have hf : f last=b := fb
          have he : e last=b := eb
          calc f.symm b = last := by rw [← hf]; simp
            _ = e.symm b := by rw [← he]; simp)
  ext x
  have hx := DFunLike.congr_fun h (e x)
  change f.symm (e x)=e.symm (e x) at hx
  rw [e.symm_apply_apply] at hx
  calc f x = f (f.symm (e x)) := congrArg f hx.symm
    _ = e x := f.apply_symm_apply _

#print axioms all_doubles
#print axioms rank_interval
#print axioms normal_injective
#print axioms period_relation
#print axioms optimal_iso
#print axioms weights_determine_hom
#print axioms no_cyclic_equality
#print axioms optimal_unique_iso

end Phase3Classification
