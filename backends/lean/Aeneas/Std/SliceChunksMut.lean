module
public import Aeneas.Std.MutAdapters
public import Aeneas.Std.SliceChunks
public meta import Aeneas.Std.Core.Iter
public section

/-! # `chunks_mut` and `chunks_exact_mut`

Like `IterMut`, these iterators keep the whole slice and the position of the next chunk. The
backward function of `next` puts the final value of a chunk back at the place that it came from.
Rust can't change the length of a chunk; the models stay total and ignore what would lie outside
the slice. -/

namespace Aeneas.Std

open Result

@[rust_type "core::slice::iter::ChunksMut" (mutRegions := #[0]) (body := .opaque)]
structure core.slice.iter.ChunksMut (T : Type _) where
  slice : Slice T
  i : Nat
  width : Usize

@[rust_type "core::slice::iter::ChunksExactMut" (mutRegions := #[0]) (body := .opaque)]
structure core.slice.iter.ChunksExactMut (T : Type _) where
  slice : Slice T
  i : Nat
  width : Usize

/-- The elements from `i` on, at most `width` of them. -/
@[expose]
def core.slice.iter.chunkAt {T : Type _} (s : Slice T) (i : Nat) (width : Usize) : Slice T :=
  .from ((s.val.drop i).take width.val) (by
    simp only [List.length_take, List.length_drop]
    have := s.property
    omega)

/-- `chunks_mut` panics if the width is 0. -/
@[expose, rust_fun "core::slice::{[@T]}::chunks_mut"]
def core.slice.Slice.chunks_mut {T : Type _} (s : Slice T) (width : Usize) :
    Result (core.slice.iter.ChunksMut T × (core.slice.iter.ChunksMut T → Slice T)) :=
  if 0 < width.val then ok (⟨s, 0, width⟩, fun it => it.slice) else fail .panic

/-- `chunks_exact_mut` panics if the width is 0. -/
@[expose, rust_fun "core::slice::{[@T]}::chunks_exact_mut"]
def core.slice.Slice.chunks_exact_mut {T : Type _} (s : Slice T) (width : Usize) :
    Result (core.slice.iter.ChunksExactMut T × (core.slice.iter.ChunksExactMut T → Slice T)) :=
  if 0 < width.val then ok (⟨s, 0, width⟩, fun it => it.slice) else fail .panic

/-- The last chunk may be shorter than the others. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksMut<'a, @T>, &'a mut [@T]>}::next"]
def core.slice.iter.IteratorChunksMut.next {T : Type _} (it : core.slice.iter.ChunksMut T) :
    Result (Option (Slice T) × core.slice.iter.ChunksMut T ×
      (core.slice.iter.ChunksMut T → Option (Slice T) → core.slice.iter.ChunksMut T)) :=
  let i := it.i
  if i < it.slice.length then
    let back later (chunk : Option (Slice T)) :=
      match chunk with
      | none => later
      | some chunk => { later with slice := later.slice.setSlice! i chunk.val }
    ok (some (chunkAt it.slice i it.width), { it with i := i + it.width.val }, back)
  else ok (none, it, fun later _ => later)

/-- The elements that do not fill a whole chunk are left out. -/
@[expose, rust_fun
  "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExactMut<'a, @T>, &'a mut [@T]>}::next"]
def core.slice.iter.IteratorChunksExactMut.next {T : Type _}
    (it : core.slice.iter.ChunksExactMut T) :
    Result (Option (Slice T) × core.slice.iter.ChunksExactMut T ×
      (core.slice.iter.ChunksExactMut T → Option (Slice T) → core.slice.iter.ChunksExactMut T)) :=
  let i := it.i
  if i + it.width.val ≤ it.slice.length then
    let back later (chunk : Option (Slice T)) :=
      match chunk with
      | none => later
      | some chunk => { later with slice := later.slice.setSlice! i chunk.val }
    ok (some (chunkAt it.slice i it.width), { it with i := i + it.width.val }, back)
  else ok (none, it, fun later _ => later)

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::ChunksMut<'a, @T>, &'a mut [@T]>"]
def core.iter.traits.iterator.IteratorChunksMut (T : Type _) :
    core.iter.traits.iterator.MutIterator (core.slice.iter.ChunksMut T) (Slice T) where
  next := core.slice.iter.IteratorChunksMut.next

@[expose, reducible, rust_trait_impl
  "core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExactMut<'a, @T>, &'a mut [@T]>"]
def core.iter.traits.iterator.IteratorChunksExactMut (T : Type _) :
    core.iter.traits.iterator.MutIterator (core.slice.iter.ChunksExactMut T) (Slice T) where
  next := core.slice.iter.IteratorChunksExactMut.next

@[simp]
theorem core.slice.iter.chunkAt_val {T : Type _} (s : Slice T) (i : Nat) (width : Usize) :
    (chunkAt s i width).val = (s.val.drop i).take width.val := by
  simp [chunkAt]

/-- Giving a chunk back unchanged changes nothing. -/
theorem core.slice.iter.setSlice!_chunkAt {T : Type _} (s : Slice T) (i : Nat) (width : Usize) :
    s.setSlice! i (chunkAt s i width).val = s := by
  rw [Slice.eq_iff, Slice.setSlice!_val, chunkAt_val]
  have length : min ((s.val.drop i).take width.val).length (s.val.length - i) =
      min width.val (s.val.length - i) := by
    simp
  rw [List.setSlice!, length, List.take_take, ← List.drop_drop, List.append_assoc]
  conv_rhs => rw [← List.take_append_drop i s.val]
  congr 1
  conv_rhs => rw [← List.take_append_drop (min width.val (s.val.length - i)) (s.val.drop i)]
  congr 2
  omega

theorem core.slice.iter.IteratorChunksMut.next.some {T : Type _} (it : ChunksMut T)
    (h : it.i < it.slice.length) :
    next it ⦃ o rest back => o = some (chunkAt it.slice it.i it.width) ∧
      rest = { it with i := it.i + it.width.val } ∧
      ∀ later chunk, back later (some chunk) =
        { later with slice := later.slice.setSlice! it.i chunk.val } ⦄ := by
  simp [next, h]

theorem core.slice.iter.IteratorChunksMut.next.none {T : Type _} (it : ChunksMut T)
    (h : it.slice.length ≤ it.i) :
    next it ⦃ o rest back => o = none ∧ rest = it ∧ ∀ later, back later none = later ⦄ := by
  simp [next, Nat.not_lt.mpr h]

theorem core.slice.iter.IteratorChunksExactMut.next.some {T : Type _} (it : ChunksExactMut T)
    (h : it.i + it.width.val ≤ it.slice.length) :
    next it ⦃ o rest back => o = some (chunkAt it.slice it.i it.width) ∧
      rest = { it with i := it.i + it.width.val } ∧
      ∀ later chunk, back later (some chunk) =
        { later with slice := later.slice.setSlice! it.i chunk.val } ⦄ := by
  simp [next, h]

theorem core.slice.iter.IteratorChunksExactMut.next.none {T : Type _} (it : ChunksExactMut T)
    (h : it.slice.length < it.i + it.width.val) :
    next it ⦃ o rest back => o = none ∧ rest = it ∧ ∀ later, back later none = later ⦄ := by
  simp [next, Nat.not_le.mpr h]

end Aeneas.Std
