module
public import SlicePartition.SlicePartition
meta import SlicePartition.SlicePartition
public section

open Aeneas Aeneas.Std Result
namespace slice_partition

theorem lower_spec (s : Slice Std.U32) (k : Std.U32)
    (n : Nat) (bound : n ≤ s.val.length)
    (partitioned : ∀ i (hi : i < s.val.length), s.val[i].val < k.val ↔ i < n) :
    lower s k ⦃ i => i.val = n ⦄ := by
  unfold lower
  refine core.slice.Slice.partition_point.spec _ s k n bound ?_
  intro i hi
  change ok (decide (s.val[i] < k), k) = _
  simp [partitioned i hi]

-- Fail on any deviation from the odd-length pivot sequence seen in Rust,
-- including the repeated call with 4. Require the fourth call to yield 3.
private def checkVisits : core.ops.function.FnMut (List Nat) Nat Bool where
  FnOnceInst := ⟨fun _ x => ok (decide (x < 4))⟩
  call_mut
    | x :: xs, y => if x == y then ok (decide (x < 4), xs) else fail .panic
    | [], _ => fail .panic

#guard (core.slice.Slice.partition_point checkVisits
    (.from [1, 2, 3, 4, 5] (by simp; scalar_tac)) [3, 4, 4, 3]).reducesTo 3#usize

theorem put_spec (s : Slice Std.U8) (i : Std.Usize) (x : Std.U32) :
    put s i x ⦃ r t =>
      if i.val + 4 ≤ s.val.length then
        r = .Ok () ∧ t.val = s.val.take i.val ++
          (core.num.U32.to_le_bytes x).val ++ s.val.drop (i.val + 4)
      else r = .Err (toStr "outside") ∧ t = s ⦄ := by
  simp only [put, core.slice.Slice.get_mut, core.slice.index.SliceIndexRangeFromUsizeSlice.get_mut]
  split
  · by_cases enough : i.val + 4 ≤ s.val.length
    · have h : 4 ≤ s.val.length - i.val := by omega
      have h' : 4 + (s.val.length - (i.val + 4)) = s.val.length - i.val := by omega
      simp [enough, h, h', core.option.Option.and_then_mut, core.ops.function.LendingSlice.call_once,
        core.slice.Slice.first_chunk_mut, Slice.drop, Slice.length,
        core.option.Option.ok_or_mut, core.result.Result.Insts.CoreOpsTry.branch_mut,
        core.result.Result.Insts.CoreOpsTry_traitFromResidualResult.from_residual, lift]
    · have h : ¬4 ≤ s.val.length - i.val := by omega
      simp [enough, h, core.option.Option.and_then_mut, core.ops.function.LendingSlice.call_once,
        core.slice.Slice.first_chunk_mut, Slice.drop, Slice.length,
        core.option.Option.ok_or_mut, core.result.Result.Insts.CoreOpsTry.branch_mut,
        core.result.Result.Insts.CoreOpsTry_traitFromResidualResult.from_residual, lift]
  · simp [core.option.Option.and_then_mut, core.option.Option.ok_or_mut,
      core.result.Result.Insts.CoreOpsTry.branch_mut,
      core.result.Result.Insts.CoreOpsTry_traitFromResidualResult.from_residual, lift]
    simp only [Slice.length] at *
    omega

private def checkWrite (i : Std.Usize) : Result (Bool × List Std.U8) := do
  let (r, s) ← put (.from [1#u8, 2#u8, 3#u8, 4#u8, 5#u8, 6#u8] (by simp; scalar_tac)) i 134678021#u32
  ok ((match r with | .Ok _ => true | .Err _ => false), s.val)

#guard (checkWrite 1#usize).reducesTo (true, [1#u8, 5#u8, 6#u8, 7#u8, 8#u8, 6#u8])
#guard (checkWrite 3#usize).reducesTo (false, [1#u8, 2#u8, 3#u8, 4#u8, 5#u8, 6#u8])
#guard (checkWrite 6#usize).reducesTo (false, [1#u8, 2#u8, 3#u8, 4#u8, 5#u8, 6#u8])
#guard (checkWrite 7#usize).reducesTo (false, [1#u8, 2#u8, 3#u8, 4#u8, 5#u8, 6#u8])

theorem narrow_spec (i : Std.I64) :
    narrow i ⦃ r => match r with
      | .Ok x => x.val = i.val
      | .Err code => code = 123#u32 ∧ (i.val < -2^31 ∨ 2^31 ≤ i.val) ⦄ := by
  unfold narrow core.convert.num.TryFromI32I64.try_from
  split
  · simp [core.option.Option.ok_or_else, I32.ofInt_val_eq]
  · simp [core.option.Option.ok_or_else, narrow.closure.Insts.CoreOpsFunctionFnOnceTupleU32.call_once]
    omega

end slice_partition
