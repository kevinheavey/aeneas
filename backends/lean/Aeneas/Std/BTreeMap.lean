module
public import Aeneas.Std.Alloc.Alloc
public import Aeneas.Std.Core.Borrow
public import Aeneas.Std.Core.Cmp
public import Aeneas.Std.Core.Default
public import Aeneas.Std.Core.Iter
public import Aeneas.Std.RangeBounds
public section

/-! Executable ordered map for Rust's standard allocator. The representation
is the entries in key order. As for Rust's collection contract, comparisons
and borrowed keys must give the same lawful, pure order. The number of
comparisons, node layout, allocator effects and destructor effects are not
observable here. -/
namespace Aeneas.Std

@[rust_trait "core::alloc::AllocatorClone" (parentClauses := ["cloneCloneInst"])]
structure core.alloc.AllocatorClone (A : Type _) where
  cloneCloneInst : core.clone.Clone A

@[expose, reducible, rust_trait_impl "core::alloc::AllocatorClone<alloc::alloc::Global>"]
def core.alloc.AllocatorCloneGlobal : core.alloc.AllocatorClone alloc.alloc.Global where
  cloneCloneInst := core.clone.CloneGlobal

namespace alloc.collections.btree.map
open Result

/-- Keep track of whether an empty map has a root. A fresh map handles
range queries without calling the bound or comparison functions. -/
@[rust_type "alloc::collections::btree::map::BTreeMap"]
structure BTreeMap (K V A : Type _) where
  entries : List (K × V)
  allocated : Bool

@[rust_type "alloc::collections::btree::map::Range"]
structure Range (K V : Type _) where
  entries : List (K × V)

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, alloc::alloc::Global>}::new"]
def BTreeMap.new (K V : Type _) : Result (BTreeMap K V alloc.alloc.Global) :=
  ok ⟨[],false⟩

@[expose, rust_fun
  "alloc::collections::btree::map::{core::default::Default<alloc::collections::btree::map::BTreeMap<@K, @V, alloc::alloc::Global>>}::default"]
def BTreeMap.default (K V : Type _) : Result (BTreeMap K V alloc.alloc.Global) :=
  BTreeMap.new K V

@[expose, reducible, rust_trait_impl
  "core::default::Default<alloc::collections::btree::map::BTreeMap<@K, @V, alloc::alloc::Global>>"]
def BTreeMap.instDefault (K V : Type _) : core.default.Default (BTreeMap K V alloc.alloc.Global) where
  default := BTreeMap.default K V

variable {K V A Q R : Type}

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::len"]
def BTreeMap.len (_ : core.alloc.AllocatorClone A) (m : BTreeMap K V A) : Result Usize :=
  if h : m.entries.length < 2^UScalarTy.Usize.numBits then ok (Usize.ofNatCore _ h)
  else fail .maximumSizeExceeded

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::is_empty"]
def BTreeMap.is_empty (_ : core.alloc.AllocatorClone A) (m : BTreeMap K V A) : Result Bool :=
  ok m.entries.isEmpty

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::first_key_value"]
def BTreeMap.first_key_value (_ : core.alloc.AllocatorClone A) (_ : core.cmp.Ord K)
    (m : BTreeMap K V A) : Result (Option (K × V)) :=
  ok m.entries.head?

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::last_key_value"]
def BTreeMap.last_key_value (_ : core.alloc.AllocatorClone A) (_ : core.cmp.Ord K)
    (m : BTreeMap K V A) : Result (Option (K × V)) :=
  ok m.entries.getLast?

/-- Split on the first key greater than or equal to the query. This
returns the stored key on a hit, even when it is only equal under Ord. -/
@[expose] def split (borrow : core.borrow.Borrow K Q) (ord : core.cmp.Ord Q) (key : Q) :
    List (K × V) → Result (List (K × V) × Option (K × V) × List (K × V))
  | [] => ok ([],none,[])
  | entry :: rest => do
    let k ← borrow.borrow entry.1
    let order ← ord.cmp k key
    match order with
    | .lt =>
      let (left,hit,right) ← split borrow ord key rest
      ok (entry :: left,hit,right)
    | .eq => ok ([],some entry,rest)
    | .gt => ok ([],none,entry :: rest)

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::get_key_value"]
def BTreeMap.get_key_value (_ : core.alloc.AllocatorClone A) (borrow : core.borrow.Borrow K Q)
    (_ : core.cmp.Ord K) (ord : core.cmp.Ord Q) (m : BTreeMap K V A) (q : Q) :
    Result (Option (K × V)) := do
  let (_,hit,_) ← split borrow ord q m.entries
  ok hit

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::get"]
def BTreeMap.get (a : core.alloc.AllocatorClone A) (borrow : core.borrow.Borrow K Q)
    (ko : core.cmp.Ord K) (ord : core.cmp.Ord Q) (m : BTreeMap K V A) (q : Q) :
    Result (Option V) := do
  let hit ← BTreeMap.get_key_value a borrow ko ord m q
  ok (hit.map Prod.snd)

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::contains_key"]
def BTreeMap.contains_key (a : core.alloc.AllocatorClone A) (borrow : core.borrow.Borrow K Q)
    (ko : core.cmp.Ord K) (ord : core.cmp.Ord Q) (m : BTreeMap K V A) (q : Q) :
    Result Bool := do
  let hit ← BTreeMap.get_key_value a borrow ko ord m q
  ok hit.isSome

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::insert"]
def BTreeMap.insert (_ : core.alloc.AllocatorClone A) (ord : core.cmp.Ord K)
    (m : BTreeMap K V A) (key : K) (value : V) : Result (Option V × BTreeMap K V A) := do
  let (left,hit,right) ← split (core.borrow.Borrow.Blanket K) ord key m.entries
  let stored := (hit.map Prod.fst).getD key
  let entries := left ++ (stored,value) :: right
  if entries.length ≤ Usize.max then ok (hit.map Prod.snd,⟨entries,true⟩)
  else fail .maximumSizeExceeded

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::remove"]
def BTreeMap.remove (_ : core.alloc.AllocatorClone A) (borrow : core.borrow.Borrow K Q)
    (_ : core.cmp.Ord K) (ord : core.cmp.Ord Q) (m : BTreeMap K V A) (q : Q) :
    Result (Option V × BTreeMap K V A) := do
  let (left,hit,right) ← split borrow ord q m.entries
  ok (hit.map Prod.snd,⟨left ++ right,m.allocated⟩)

open core.ops.range (Bound RangeBounds)

/-- Check both bounded endpoints before iteration, even if there are
no keys between the endpoints. Equal exclusive endpoints panic. -/
@[expose] def validate (ord : core.cmp.Ord Q) (low high : Bound Q) : Result Unit :=
  match low, high with
  | .Unbounded, _ | _, .Unbounded => ok ()
  | .Excluded a, .Excluded b => do
    let order ← ord.cmp a b
    if order == .lt then ok () else fail .panic
  | .Included a, .Included b | .Included a, .Excluded b | .Excluded a, .Included b => do
    let order ← ord.cmp a b
    if order == .gt then fail .panic else ok ()

@[expose] def above (ord : core.cmp.Ord Q) (low : Bound Q) (k : Q) : Result Bool := do
  match low with
  | .Unbounded => ok true
  | .Included a =>
    let order ← ord.cmp k a
    ok (order != .lt)
  | .Excluded a =>
    let order ← ord.cmp k a
    ok (order == .gt)

@[expose] def below (ord : core.cmp.Ord Q) (high : Bound Q) (k : Q) : Result Bool := do
  match high with
  | .Unbounded => ok true
  | .Included b =>
    let order ← ord.cmp k b
    ok (order != .gt)
  | .Excluded b =>
    let order ← ord.cmp k b
    ok (order == .lt)

@[expose] def between (borrow : core.borrow.Borrow K Q) (ord : core.cmp.Ord Q)
    (low high : Bound Q) : List (K × V) → Result (List (K × V))
  | [] => ok []
  | e :: es => do
    let k ← borrow.borrow e.1
    let take ← above ord low k
    if take then
      let keep ← below ord high k
      if keep then
        let tail ← between borrow ord low high es
        ok (e :: tail)
      else ok []
    else between borrow ord low high es

@[expose, rust_fun
  "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, @V, @A>}::range"]
def BTreeMap.range (_ : core.alloc.AllocatorClone A) (ord : core.cmp.Ord Q)
    (borrow : core.borrow.Borrow K Q) (_ : core.cmp.Ord K)
    (bounds : RangeBounds R Q) (m : BTreeMap K V A) (r : R) : Result (Range K V) := do
  if !m.allocated then ok ⟨[]⟩
  else
    let low ← bounds.start_bound r
    let high ← bounds.end_bound r
    validate ord low high
    let entries ← between borrow ord low high m.entries
    ok ⟨entries⟩

@[expose, rust_fun
  "alloc::collections::btree::map::{core::iter::traits::iterator::Iterator<alloc::collections::btree::map::Range<'a, @K, @V>, (&'a @K, &'a @V)>}::next"]
def Range.next (r : Range K V) : Result (Option (K × V) × Range K V) :=
  ok (r.entries.head?,⟨r.entries.tail⟩)

@[expose, rust_fun
  "alloc::collections::btree::map::{core::iter::traits::double_ended::DoubleEndedIterator<alloc::collections::btree::map::Range<'a, @K, @V>, (&'_ @K, &'_ @V)>}::next_back"]
def Range.next_back (r : Range K V) : Result (Option (K × V) × Range K V) :=
  ok (r.entries.getLast?,⟨r.entries.dropLast⟩)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<alloc::collections::btree::map::Range<'a, @K, @V>, (&'a @K, &'a @V)>"]
def Range.iterator (K V : Type) :
    core.iter.traits.iterator.Iterator (Range K V) (K × V) where
  next := Range.next

@[expose, reducible, rust_trait_impl
  "core::iter::traits::double_ended::DoubleEndedIterator<alloc::collections::btree::map::Range<'a, @K, @V>, (&'a @K, &'a @V)>"]
def Range.doubleEnded (K V : Type) :
    core.iter.traits.double_ended.DoubleEndedIterator (Range K V) (K × V) where
  iteratorInst := Range.iterator K V
  next_back := Range.next_back

end alloc.collections.btree.map
end Aeneas.Std
