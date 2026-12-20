module
public import Aeneas.Std.Core.Cmp
public section

namespace Aeneas.Std
open Result

/-- Compare tuple components from left to right. Never evaluate a later
comparison after a mismatch, panic or divergence. -/
@[expose, rust_fun
  "core::tuple::{core::cmp::PartialEq<(@X, @W, @V, @U, @T), (@X, @W, @V, @U, @T)>}::eq"]
def core.tuple.PartialEqTuple5.eq {A B C D E : Type _}
    (a : core.cmp.PartialEq A A) (b : core.cmp.PartialEq B B) (c : core.cmp.PartialEq C C)
    (d : core.cmp.PartialEq D D) (e : core.cmp.PartialEq E E)
    (x y : A × B × C × D × E) : Result Bool := do
  let (xa,xb,xc,xd,xe) := x
  let (ya,yb,yc,yd,ye) := y
  if ← a.eq xa ya then
    if ← b.eq xb yb then
      if ← c.eq xc yc then
        core.tuple.PartialEqPair.eq d e (xd,xe) (yd,ye)
      else ok false
    else ok false
  else ok false

def core.cmp.PartialEq.Exact {T : Type _} (eq : core.cmp.PartialEq T T) : Prop :=
  ∀ x y, eq.eq x y ⦃ b => b ↔ x = y ⦄

theorem core.tuple.PartialEqTuple5.eq_spec {A B C D E : Type _}
    {a : core.cmp.PartialEq A A} {b : core.cmp.PartialEq B B} {c : core.cmp.PartialEq C C}
    {d : core.cmp.PartialEq D D} {e : core.cmp.PartialEq E E}
    (ha : a.Exact) (hb : b.Exact) (hc : c.Exact) (hd : d.Exact) (he : e.Exact)
    (x y : A × B × C × D × E) :
    core.tuple.PartialEqTuple5.eq a b c d e x y ⦃ same => same ↔ x = y ⦄ := by
  rcases x with ⟨xa,xb,xc,xd,xe⟩
  rcases y with ⟨ya,yb,yc,yd,ye⟩
  unfold core.tuple.PartialEqTuple5.eq core.tuple.PartialEqPair.eq
  apply WP.spec_bind (ha _ _)
  rintro (_|_) h
  · simp_all
  simp only [ite_true]
  apply WP.spec_bind (hb _ _)
  rintro (_|_) k
  · simp_all
  simp only [ite_true]
  apply WP.spec_bind (hc _ _)
  rintro (_|_) l
  · simp_all
  simp only [ite_true]
  apply WP.spec_bind (hd _ _)
  rintro (_|_) m
  · simp_all
  simp only [ite_true]
  apply WP.spec_mono (he _ _)
  intro r n
  simp_all

end Aeneas.Std
