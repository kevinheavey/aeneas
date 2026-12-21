module
public import Aeneas.Std.Alloc.Vec
public import Aeneas.Std.Core.Ops
public section

namespace Aeneas.Std.alloc.vec
open Result

/-- Invoke the generator in order, passing its state to the next call. -/
@[expose]
def Vec.generate {T F : Type _} (fn : core.ops.function.FnMut F Unit T) :
    Nat → F → Result (List T)
  | 0, _ => ok []
  | k+1, f =>
    bind (fn.call_mut f ()) fun p =>
    bind (generate fn k p.2) fun tail => ok (p.1 :: tail)

/-- Like `push`, this models the elements. Allocation and drops are outside
the model. Shrinking or keeping the length makes no generator calls. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::resize_with" (keepParams := [true,false,true])]
def Vec.resize_with {T F : Type _} (fn : core.ops.function.FnMut F Unit T)
    (v : Vec T) (len : Usize) (f : F) : Result (Vec T) := do
  let extra ← generate fn (len.val - v.val.length) f
  let out := v.val.take len.val ++ extra
  if h : out.length ≤ Usize.max then ok (.from out h)
  else fail .maximumSizeExceeded

/-- Discard the modeled vector wrapper, retaining the exact slice. -/
@[expose, rust_fun "alloc::vec::{alloc::vec::Vec<@T>}::into_boxed_slice" (keepParams := [true,false])]
def Vec.into_boxed_slice {T : Type _} (v : Vec T) : Result (Slice T) :=
  ok v.slice

@[step]
theorem Vec.into_boxed_slice.spec {T : Type _} (v : Vec T) :
    v.into_boxed_slice ⦃ s => s.val = v.val ⦄ := by
  simp [Vec.into_boxed_slice, Vec.val]

namespace Vec
variable {T F : Type _} (fn : core.ops.function.FnMut F Unit T)

theorem generate.failure {n : Nat} (f : F) (error : Error)
    (stop : fn.call_mut f () = fail error) :
    generate fn (n + 1) f = fail error := by
  simp [generate,stop]

theorem generate.constant (n : Nat) (f : F) (x : T) (call : fn.call_mut f () = ok (x,f)) :
    generate fn n f = ok (List.replicate n x) := by
  induction n with
  | zero => rfl
  | succ n ih => simp [generate,call,ih,List.replicate_succ]

theorem resize_with.eq (v : Vec T) (len : Usize) (f : F)
    {xs : List T} (run : generate fn (len.val - v.val.length) f = ok xs)
    (size : xs.length = len.val - v.val.length) :
    resize_with fn v len f = ok (Vec.from (v.val.take len.val ++ xs) (by
      rw [List.length_append,List.length_take,size]
      have : len.val ≤ Usize.max := by scalar_tac
      omega)) := by
  have h : (v.val.take len.val ++ xs).length ≤ Usize.max := by
    rw [List.length_append,List.length_take,size]
    have : len.val ≤ Usize.max := by scalar_tac
    omega
  simp only [resize_with,run,bind_tc_ok,h,↓reduceDIte]

theorem resize_with.shrink (v : Vec T) (len : Usize) (f : F) (h : len.val ≤ v.val.length) :
    resize_with fn v len f = ok (.from (v.val.take len.val) (by simp)) := by
  have z : len.val - v.val.length = 0 := by omega
  have e := resize_with.eq fn v len f (xs := []) (by rw [z]; rfl) z.symm
  simpa using e

@[step]
theorem resize_with.constant (v : Vec T) (len : Usize) (f : F) (x : T)
    (call : fn.call_mut f () = ok (x,f)) :
    resize_with fn v len f ⦃ out =>
      out.val = v.val.take len.val ++ List.replicate (len.val - v.val.length) x ∧
      out.val.length = len.val ⦄ := by
  rw [resize_with.eq fn v len f (generate.constant fn _ f x call) (by simp)]
  simp
  omega

end Vec
end Aeneas.Std.alloc.vec
