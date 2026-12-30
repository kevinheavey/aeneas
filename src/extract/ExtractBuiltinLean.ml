(** THIS FILE WAS AUTOMATICALLY GENERATED FROM LEAN: DO NOT MODIFY DIRECTLY *)
open ExtractBuiltinCore

let lean_builtin_types =
  [
    (* file: "Aeneas/Std/Alloc/Alloc.lean", line: 12 *)
    mk_type "alloc::alloc::Global" "alloc.alloc.Global"
      ~kind:(KEnum [ ("Mk", Some "mk") ]);
    (* file: "Aeneas/Std/Cow.lean", line: 23 *)
    mk_type "alloc::borrow::Cow" "alloc.borrow.Cow"
      ~kind:(KEnum [ ("Borrowed", Some "Borrowed"); ("Owned", Some "Owned") ]);
    (* file: "Aeneas/Std/BTreeMap.lean", line: 30 *)
    mk_type "alloc::collections::btree::map::BTreeMap"
      "alloc.collections.btree.map.BTreeMap"
      ~kind:
        (KStruct
           [ ("entries", Some "entries"); ("allocated", Some "allocated") ]);
    (* file: "Aeneas/Std/BTreeMap.lean", line: 35 *)
    mk_type "alloc::collections::btree::map::Range"
      "alloc.collections.btree.map.Range"
      ~kind:(KStruct [ ("entries", Some "entries") ]);
    (* file: "Aeneas/Std/Alloc/String.lean", line: 8 *)
    mk_type "alloc::string::String" "String";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 30 *)
    mk_type "alloc::vec::Vec" "alloc.vec.Vec"
      ~kind:(KStruct [ ("slice", Some "slice") ]);
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 11 *)
    mk_type "alloc::vec::into_iter::IntoIter" "alloc.vec.into_iter.IntoIter"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Core/Alloc.lean", line: 8 *)
    mk_type "core::alloc::layout::Layout" "core.alloc.layout.Layout"
      ~kind:(KStruct [ ("size", Some "size"); ("align", Some "align") ]);
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 126 *)
    mk_type "core::array::TryFromSliceError" "core.array.TryFromSliceError";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 558 *)
    mk_type "core::array::iter::IntoIter" "core.array.iter.IntoIter";
    (* file: "Aeneas/Std/LazyCell.lean", line: 20 *)
    mk_type "core::cell::lazy::LazyCell" "core.cell.lazy.LazyCell"
      ~kind:(KStruct [ ("init", Some "init") ]);
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 62 *)
    mk_type "core::cmp::Ordering" "Ordering"
      ~kind:
        (KEnum
           [ ("Less", Some "lt"); ("Equal", Some "eq"); ("Greater", Some "gt") ]);
    (* file: "Aeneas/Std/Core/Arch.lean", line: 14 *)
    mk_type "core::core_arch::x86::__m128i" "core.core_arch.x86.__m128i";
    (* file: "Aeneas/Std/Core/Arch.lean", line: 19 *)
    mk_type "core::core_arch::x86::__m256i" "core.core_arch.x86.__m256i";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 49 *)
    mk_type "core::fmt::Arguments" "core.fmt.Arguments";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 10 *)
    mk_type "core::fmt::Error" "core.fmt.Error";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 14 *)
    mk_type "core::fmt::Formatter" "core.fmt.Formatter";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 52 *)
    mk_type "core::fmt::rt::Argument" "core.fmt.rt.Argument";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 362 *)
    mk_type "core::iter::adapters::chain::Chain"
      "core.iter.adapters.chain.Chain";
    (* file: "Aeneas/Std/IteratorCopied.lean", line: 10 *)
    mk_type "core::iter::adapters::copied::Copied"
      "core.iter.adapters.copied.Copied"
      ~kind:(KStruct [ ("it", Some "it") ]);
    (* file: "Aeneas/Std/Core/Iter.lean", line: 48 *)
    mk_type "core::iter::adapters::enumerate::Enumerate"
      "core.iter.adapters.enumerate.Enumerate"
      ~kind:(KStruct [ ("iter", Some "iter"); ("count", Some "count") ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 423 *)
    mk_type "core::iter::adapters::filter::Filter"
      "core.iter.adapters.filter.Filter"
      ~kind:(KStruct [ ("inner", Some "inner"); ("pred", Some "pred") ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 152 *)
    mk_type "core::iter::adapters::filter_map::FilterMap"
      "core.iter.adapters.filter_map.FilterMap"
      ~kind:(KStruct [ ("iter", Some "inner"); ("f", Some "f") ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 737 *)
    mk_type "core::iter::adapters::flatten::FlatMap"
      "core.iter.adapters.flatten.FlatMap"
      ~kind:
        (KStruct
           [
             ("outer", Some "outer");
             ("callback", Some "callback");
             ("inner", Some "inner");
           ]);
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 40 *)
    mk_type "core::iter::adapters::flatten::Flatten"
      "core.iter.adapters.flatten.Flatten";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 1080 *)
    mk_type "core::iter::adapters::map::Map" "core.iter.adapters.map.Map"
      ~kind:(KStruct [ ("iter", Some "iter"); ("f", Some "f") ]);
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 12 *)
    mk_type "core::iter::adapters::peekable::Peekable"
      "core.iter.adapters.peekable.Peekable";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 58 *)
    mk_type "core::iter::adapters::rev::Rev" "core.iter.adapters.rev.Rev"
      ~kind:(KStruct [ ("iter", Some "iter") ]);
    (* file: "Aeneas/Std/Core/Iter.lean", line: 42 *)
    mk_type "core::iter::adapters::step_by::StepBy"
      "core.iter.adapters.step_by.StepBy";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 53 *)
    mk_type "core::iter::adapters::take::Take" "core.iter.adapters.take.Take"
      ~kind:(KStruct [ ("iter", Some "iter"); ("n", Some "n") ]);
    (* file: "Aeneas/Std/Core/Iter.lean", line: 62 *)
    mk_type "core::iter::adapters::take_while::TakeWhile"
      "core.iter.adapters.take_while.TakeWhile"
      ~kind:
        (KStruct
           [
             ("iter", Some "iter");
             ("flag", Some "flag");
             ("predicate", Some "predicate");
           ]);
    (* file: "Aeneas/Std/Core/Iter.lean", line: 72 *)
    mk_type "core::iter::adapters::zip::Zip" "core.iter.adapters.zip.Zip"
      ~kind:(KStruct [ ("fst", Some "fst"); ("snd", Some "snd") ]);
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 10 *)
    mk_type "core::iter::sources::empty::Empty" "core.iter.sources.empty.Empty";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 329 *)
    mk_type "core::iter::sources::once::Once" "core.iter.sources.once.Once";
    (* file: "Aeneas/Std/ParseInt.lean", line: 9 *)
    mk_type "core::num::error::IntErrorKind" "core.num.error.IntErrorKind"
      ~kind:
        (KEnum
           [
             ("Empty", Some "Empty");
             ("InvalidDigit", Some "InvalidDigit");
             ("PosOverflow", Some "PosOverflow");
             ("NegOverflow", Some "NegOverflow");
             ("Zero", Some "Zero");
             ("NotAPowerOfTwo", Some "NotAPowerOfTwo");
           ]);
    (* file: "Aeneas/Std/ParseInt.lean", line: 13 *)
    mk_type "core::num::error::ParseIntError" "core.num.error.ParseIntError"
      ~kind:(KStruct [ ("kind", Some "kind") ]);
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 815 *)
    mk_type "core::num::error::TryFromIntError" "core.num.error.TryFromIntError";
    (* file: "Aeneas/Std/Scalar/NonZero.lean", line: 34 *)
    mk_type "core::num::nonzero::NonZero" "core.num.nonzero.NonZero";
    (* file: "Aeneas/Std/Core/Ops.lean", line: 172 *)
    mk_type "core::ops::control_flow::ControlFlow"
      "core.ops.control_flow.ControlFlow"
      ~kind:(KEnum [ ("Continue", Some "Continue"); ("Break", Some "Break") ]);
    (* file: "Aeneas/Std/RangeBounds.lean", line: 13 *)
    mk_type "core::ops::range::Bound" "core.ops.range.Bound"
      ~kind:
        (KEnum
           [
             ("Included", Some "Included");
             ("Excluded", Some "Excluded");
             ("Unbounded", Some "Unbounded");
           ]);
    (* file: "Aeneas/Std/Range.lean", line: 16 *)
    mk_type "core::ops::range::Range" "core.ops.range.Range"
      ~kind:(KStruct [ ("start", Some "start"); ("end", Some "end") ]);
    (* file: "Aeneas/Std/Core/Core.lean", line: 105 *)
    mk_type "core::ops::range::RangeFrom" "core.ops.range.RangeFrom"
      ~kind:(KStruct [ ("start", Some "start") ]);
    (* file: "Aeneas/Std/Range.lean", line: 31 *)
    mk_type "core::ops::range::RangeFull" "core.ops.range.RangeFull";
    (* file: "Aeneas/Std/Range.lean", line: 39 *)
    mk_type "core::ops::range::RangeInclusive" "core.ops.range.RangeInclusive"
      ~kind:
        (KStruct
           [
             ("start", Some "start");
             ("end", Some "end");
             ("exhausted", Some "exhausted");
           ]);
    (* file: "Aeneas/Std/Range.lean", line: 22 *)
    mk_type "core::ops::range::RangeTo" "core.ops.range.RangeTo"
      ~kind:(KStruct [ ("end", Some "end") ]);
    (* file: "Aeneas/Std/RangeBounds.lean", line: 9 *)
    mk_type "core::ops::range::RangeToInclusive"
      "core.ops.range.RangeToInclusive"
      ~kind:(KStruct [ ("end", Some "end") ]);
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 10 *)
    mk_type "core::option::IntoIter" "core.option.IntoIter";
    (* file: "Aeneas/Std/Core/Core.lean", line: 14 *)
    mk_type "core::option::Option" "Option" ~prefix_variant_names:false
      ~kind:(KEnum [ ("None", Some "none"); ("Some", Some "some") ]);
    (* file: "Aeneas/Std/Core/Panic.lean", line: 9 *)
    mk_type "core::panic::panic_info::PanicInfo"
      "core.panic.panic_info.PanicInfo";
    (* file: "Aeneas/Std/Core/Core.lean", line: 109 *)
    mk_type "core::panicking::AssertKind" "core.panicking.AssertKind"
      ~kind:
        (KEnum [ ("Eq", Some "Eq"); ("Ne", Some "Ne"); ("Match", Some "Match") ]);
    (* file: "Aeneas/Std/Core/Pin.lean", line: 8 *)
    mk_type "core::pin::Pin" "core.pin.Pin";
    (* file: "Aeneas/Std/Core/Pin.lean", line: 12 *)
    mk_type "core::pin::helper::PinHelper" "core.pin.helper.PinHelper";
    (* file: "Aeneas/Std/Core/Ptr.lean", line: 77 *)
    mk_type "core::ptr::alignment::Alignment" "core.ptr.alignment.Alignment";
    (* file: "Aeneas/Std/Core/Ptr.lean", line: 10 *)
    mk_type "core::ptr::alignment::AlignmentEnum"
      "core.ptr.alignment.AlignmentEnum"
      ~kind:
        (KEnum
           [
             ("_Align1Shl0", Some "_Align1Shl0");
             ("_Align1Shl1", Some "_Align1Shl1");
             ("_Align1Shl2", Some "_Align1Shl2");
             ("_Align1Shl3", Some "_Align1Shl3");
             ("_Align1Shl4", Some "_Align1Shl4");
             ("_Align1Shl5", Some "_Align1Shl5");
             ("_Align1Shl6", Some "_Align1Shl6");
             ("_Align1Shl7", Some "_Align1Shl7");
             ("_Align1Shl8", Some "_Align1Shl8");
             ("_Align1Shl9", Some "_Align1Shl9");
             ("_Align1Shl10", Some "_Align1Shl10");
             ("_Align1Shl11", Some "_Align1Shl11");
             ("_Align1Shl12", Some "_Align1Shl12");
             ("_Align1Shl13", Some "_Align1Shl13");
             ("_Align1Shl14", Some "_Align1Shl14");
             ("_Align1Shl15", Some "_Align1Shl15");
             ("_Align1Shl16", Some "_Align1Shl16");
             ("_Align1Shl17", Some "_Align1Shl17");
             ("_Align1Shl18", Some "_Align1Shl18");
             ("_Align1Shl19", Some "_Align1Shl19");
             ("_Align1Shl20", Some "_Align1Shl20");
             ("_Align1Shl21", Some "_Align1Shl21");
             ("_Align1Shl22", Some "_Align1Shl22");
             ("_Align1Shl23", Some "_Align1Shl23");
             ("_Align1Shl24", Some "_Align1Shl24");
             ("_Align1Shl25", Some "_Align1Shl25");
             ("_Align1Shl26", Some "_Align1Shl26");
             ("_Align1Shl27", Some "_Align1Shl27");
             ("_Align1Shl28", Some "_Align1Shl28");
             ("_Align1Shl29", Some "_Align1Shl29");
             ("_Align1Shl30", Some "_Align1Shl30");
             ("_Align1Shl31", Some "_Align1Shl31");
             ("_Align1Shl32", Some "_Align1Shl32");
             ("_Align1Shl33", Some "_Align1Shl33");
             ("_Align1Shl34", Some "_Align1Shl34");
             ("_Align1Shl35", Some "_Align1Shl35");
             ("_Align1Shl36", Some "_Align1Shl36");
             ("_Align1Shl37", Some "_Align1Shl37");
             ("_Align1Shl38", Some "_Align1Shl38");
             ("_Align1Shl39", Some "_Align1Shl39");
             ("_Align1Shl40", Some "_Align1Shl40");
             ("_Align1Shl41", Some "_Align1Shl41");
             ("_Align1Shl42", Some "_Align1Shl42");
             ("_Align1Shl43", Some "_Align1Shl43");
             ("_Align1Shl44", Some "_Align1Shl44");
             ("_Align1Shl45", Some "_Align1Shl45");
             ("_Align1Shl46", Some "_Align1Shl46");
             ("_Align1Shl47", Some "_Align1Shl47");
             ("_Align1Shl48", Some "_Align1Shl48");
             ("_Align1Shl49", Some "_Align1Shl49");
             ("_Align1Shl50", Some "_Align1Shl50");
             ("_Align1Shl51", Some "_Align1Shl51");
             ("_Align1Shl52", Some "_Align1Shl52");
             ("_Align1Shl53", Some "_Align1Shl53");
             ("_Align1Shl54", Some "_Align1Shl54");
             ("_Align1Shl55", Some "_Align1Shl55");
             ("_Align1Shl56", Some "_Align1Shl56");
             ("_Align1Shl57", Some "_Align1Shl57");
             ("_Align1Shl58", Some "_Align1Shl58");
             ("_Align1Shl59", Some "_Align1Shl59");
             ("_Align1Shl60", Some "_Align1Shl60");
             ("_Align1Shl61", Some "_Align1Shl61");
             ("_Align1Shl62", Some "_Align1Shl62");
             ("_Align1Shl63", Some "_Align1Shl63");
           ]);
    (* file: "Aeneas/Std/Core/Result.lean", line: 7 *)
    mk_type "core::result::Result" "core.result.Result"
      ~kind:(KEnum [ ("Ok", Some "Ok"); ("Err", Some "Err") ]);
    (* file: "Aeneas/Std/SliceChunks.lean", line: 10 *)
    mk_type "core::slice::iter::Chunks" "core.slice.iter.Chunks"
      ~kind:
        (KStruct
           [
             ("rest", Some "rest");
             ("width", Some "width");
             ("positive", Some "positive");
           ]);
    (* file: "Aeneas/Std/SliceIter.lean", line: 210 *)
    mk_type "core::slice::iter::ChunksExact" "core.slice.iter.ChunksExact";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 24 *)
    mk_type "core::slice::iter::ChunksExactMut" "core.slice.iter.ChunksExactMut"
      ~mut_regions:[ 0 ];
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 18 *)
    mk_type "core::slice::iter::ChunksMut" "core.slice.iter.ChunksMut"
      ~mut_regions:[ 0 ];
    (* file: "Aeneas/Std/SliceIter.lean", line: 23 *)
    mk_type "core::slice::iter::Iter" "core.slice.iter.Iter"
      ~kind:(KStruct [ ("slice", Some "slice"); ("i", Some "i") ]);
    (* file: "Aeneas/Std/SliceIter.lean", line: 30 *)
    mk_type "core::slice::iter::IterMut" "core.slice.iter.IterMut"
      ~mut_regions:[ 0 ];
    (* file: "Aeneas/Std/SliceWindows.lean", line: 9 *)
    mk_type "core::slice::iter::Windows" "core.slice.iter.Windows"
      ~kind:
        (KStruct
           [
             ("rest", Some "rest");
             ("width", Some "width");
             ("positive", Some "positive");
           ]);
    (* file: "Aeneas/Std/StringIter.lean", line: 84 *)
    mk_type "core::str::iter::Bytes" "core.str.iter.Bytes";
    (* file: "Aeneas/Std/StringIter.lean", line: 9 *)
    mk_type "core::str::iter::Chars" "core.str.iter.Chars";
    (* file: "Aeneas/Std/Core/Atomic.lean", line: 8 *)
    mk_type "core::sync::atomic::AtomicBool" "core.sync.atomic.AtomicBool";
    (* file: "Aeneas/Std/Core/Atomic.lean", line: 12 *)
    mk_type "core::sync::atomic::AtomicU32" "core.sync.atomic.AtomicU32";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 12 *)
    mk_type "fearless_simd::generated::avx2::Avx2" "FearlessSimd.Avx2";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 42 *)
    mk_type "fearless_simd::generated::simd_types::mask8x16"
      "FearlessSimd.Mask16";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 45 *)
    mk_type "fearless_simd::generated::simd_types::mask8x32"
      "FearlessSimd.Mask32";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 30 *)
    mk_type "fearless_simd::generated::simd_types::u16x8" "FearlessSimd.Halves";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 33 *)
    mk_type "fearless_simd::generated::simd_types::u32x4" "FearlessSimd.Words4";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 39 *)
    mk_type "fearless_simd::generated::simd_types::u32x8" "FearlessSimd.Words8";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 36 *)
    mk_type "fearless_simd::generated::simd_types::u64x2"
      "FearlessSimd.DoubleWords";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 24 *)
    mk_type "fearless_simd::generated::simd_types::u8x16" "FearlessSimd.Bytes16";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 27 *)
    mk_type "fearless_simd::generated::simd_types::u8x32" "FearlessSimd.Bytes32";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 15 *)
    mk_type "fearless_simd::generated::sse2::Sse2" "FearlessSimd.Sse2";
    (* file: "Aeneas/Std/HashMap.lean", line: 102 *)
    mk_type "std::collections::hash::map::Entry"
      "std.collections.hash.map.Entry"
      ~keep_params:(Some [ true; true; false ])
      ~mut_regions:[ 0 ]
      ~kind:(KEnum [ ("Occupied", Some "Occupied"); ("Vacant", Some "Vacant") ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 15 *)
    mk_type "std::collections::hash::map::HashMap"
      "std.collections.hash.map.HashMap"
      ~keep_params:(Some [ true; true; false; false ])
      ~kind:(KStruct [ ("entries", Some "entries") ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 89 *)
    mk_type "std::collections::hash::map::OccupiedEntry"
      "std.collections.hash.map.OccupiedEntry"
      ~keep_params:(Some [ true; true; false ])
      ~mut_regions:[ 0 ];
    (* file: "Aeneas/Std/HashMap.lean", line: 96 *)
    mk_type "std::collections::hash::map::VacantEntry"
      "std.collections.hash.map.VacantEntry"
      ~keep_params:(Some [ true; true; false ])
      ~mut_regions:[ 0 ];
    (* file: "Aeneas/Std/HashSet.lean", line: 15 *)
    mk_type "std::collections::hash::set::HashSet"
      "std.collections.hash.set.HashSet"
      ~keep_params:(Some [ true; false; false ])
      ~kind:(KStruct [ ("keys", Some "keys") ]);
  ]

let lean_builtin_consts =
  [
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 23 *)
    mk_global
      "core::num::nonzero::{core::num::nonzero::NonZero<u64, \
       core::num::niche_types::NonZeroU64Inner>}::MIN"
      "core.num.nonzero.NonZeroU64.MIN" ~can_fail:false;
  ]

let lean_builtin_funs =
  [
    (* file: "Aeneas/Std/Alloc/Alloc.lean", line: 15 *)
    mk_fun "alloc::alloc::{core::clone::Clone<alloc::alloc::Global>}::clone"
      "alloc.alloc.CloneGlobal.clone";
    (* file: "Aeneas/Std/Cow.lean", line: 143 *)
    mk_fun "alloc::borrow::{alloc::borrow::Cow<'0, @B, @O>}::into_owned"
      "alloc.borrow.Cow.into_owned";
    (* file: "Aeneas/Std/Cow.lean", line: 197 *)
    mk_fun
      "alloc::borrow::{core::fmt::Display<alloc::borrow::Cow<'0, @B, @O>>}::fmt"
      "alloc.borrow.Cow.Insts.CoreFmtDisplay.fmt";
    (* file: "Aeneas/Std/Cow.lean", line: 28 *)
    mk_fun
      "alloc::borrow::{core::ops::deref::Deref<alloc::borrow::Cow<'0, @B, @O>, \
       @B>}::deref"
      "alloc.borrow.Cow.deref";
    (* file: "Aeneas/Std/String.lean", line: 98 *)
    mk_fun
      "alloc::boxed::convert::{core::convert::From<Box<str>, &'0 str>}::from"
      "alloc.boxed.FromStr.from";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 43 *)
    mk_fun "alloc::boxed::{core::clone::Clone<Box<@T>>}::clone"
      "alloc.boxed.CloneBox.clone"
      ~keep_params:(Some [ true; false ])
      ~keep_trait_clauses:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 54 *)
    mk_fun "alloc::boxed::{core::cmp::PartialEq<Box<@T>, Box<@T>>}::eq"
      "alloc.boxed.PartialEqBox.eq"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 34 *)
    mk_fun "alloc::boxed::{core::convert::AsMut<Box<@T>, @T>}::as_mut"
      "alloc.boxed.AsMutBox.as_mut"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false;
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 66 *)
    mk_fun "alloc::boxed::{core::convert::AsRef<Box<@T>, @T>}::as_ref"
      "alloc.boxed.AsRefBox.as_ref"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/BorrowFilter.lean", line: 36 *)
    mk_fun "alloc::boxed::{core::default::Default<Box<[@T]>>}::default"
      "alloc.boxed.DefaultBoxSlice.default";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 13 *)
    mk_fun "alloc::boxed::{core::ops::deref::Deref<Box<@T>, @T>}::deref"
      "alloc.boxed.Box.deref"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false;
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 16 *)
    mk_fun "alloc::boxed::{core::ops::deref::DerefMut<Box<@T>, @T>}::deref_mut"
      "alloc.boxed.Box.deref_mut"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false;
    (* file: "Aeneas/Std/BTreeMap.lean", line: 110 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::contains_key"
      "alloc.collections.btree.map.BTreeMap.contains_key";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 67 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::first_key_value"
      "alloc.collections.btree.map.BTreeMap.first_key_value";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 102 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::get"
      "alloc.collections.btree.map.BTreeMap.get";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 94 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::get_key_value"
      "alloc.collections.btree.map.BTreeMap.get_key_value";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 118 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::insert"
      "alloc.collections.btree.map.BTreeMap.insert";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 62 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::is_empty"
      "alloc.collections.btree.map.BTreeMap.is_empty";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 73 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::last_key_value"
      "alloc.collections.btree.map.BTreeMap.last_key_value";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 56 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::len"
      "alloc.collections.btree.map.BTreeMap.len";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 184 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::range"
      "alloc.collections.btree.map.BTreeMap.range";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 128 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, @A>}::remove"
      "alloc.collections.btree.map.BTreeMap.remove";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 39 *)
    mk_fun
      "alloc::collections::btree::map::{alloc::collections::btree::map::BTreeMap<@K, \
       @V, alloc::alloc::Global>}::new"
      "alloc.collections.btree.map.BTreeMap.new";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 44 *)
    mk_fun
      "alloc::collections::btree::map::{core::default::Default<alloc::collections::btree::map::BTreeMap<@K, \
       @V, alloc::alloc::Global>>}::default"
      "alloc.collections.btree.map.BTreeMap.default";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 202 *)
    mk_fun
      "alloc::collections::btree::map::{core::iter::traits::double_ended::DoubleEndedIterator<alloc::collections::btree::map::Range<'a, \
       @K, @V>, (&'_ @K, &'_ @V)>}::next_back"
      "alloc.collections.btree.map.Range.next_back";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 197 *)
    mk_fun
      "alloc::collections::btree::map::{core::iter::traits::iterator::Iterator<alloc::collections::btree::map::Range<'a, \
       @K, @V>, (&'a @K, &'a @V)>}::next"
      "alloc.collections.btree.map.Range.next";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 201 *)
    mk_fun "alloc::fmt::format" "alloc.fmt.format";
    (* file: "Aeneas/Std/Alloc/Slice.lean", line: 26 *)
    mk_fun "alloc::slice::{[@T]}::into_vec" "alloc.slice.Slice.into_vec"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Alloc/Slice.lean", line: 11 *)
    mk_fun "alloc::slice::{[@T]}::to_vec" "alloc.slice.Slice.to_vec";
    (* file: "Aeneas/Std/StringBorrow.lean", line: 23 *)
    mk_fun
      "alloc::str::{alloc::borrow::ToOwned<str, \
       alloc::string::String>}::to_owned"
      "Str.Insts.AllocBorrowToOwnedString.to_owned";
    (* file: "Aeneas/Std/StringBorrow.lean", line: 12 *)
    mk_fun
      "alloc::str::{core::borrow::Borrow<alloc::string::String, str>}::borrow"
      "alloc.string.String.Insts.CoreBorrowBorrowStr.borrow";
    (* file: "Aeneas/Std/Cow.lean", line: 161 *)
    mk_fun "alloc::string::{alloc::string::String}::from_utf8_lossy"
      "alloc.string.String.from_utf8_lossy";
    (* file: "Aeneas/Std/Cow.lean", line: 151 *)
    mk_fun "alloc::string::{alloc::string::String}::len"
      "alloc.string.String.len";
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 12 *)
    mk_fun "alloc::string::{core::clone::Clone<alloc::string::String>}::clone"
      "alloc.string.String.Insts.CoreCloneClone.clone";
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 15 *)
    mk_fun
      "alloc::string::{core::clone::Clone<alloc::string::String>}::clone_from"
      "alloc.string.String.Insts.CoreCloneClone.clone_from";
    (* file: "Aeneas/Std/Cow.lean", line: 81 *)
    mk_fun
      "alloc::string::{core::cmp::PartialEq<alloc::string::String, \
       alloc::string::String>}::eq"
      "alloc.string.String.Insts.CoreCmpPartialEqString.eq";
    (* file: "Aeneas/Std/Cow.lean", line: 104 *)
    mk_fun
      "alloc::string::{core::cmp::PartialEq<alloc::string::String, str>}::eq"
      "alloc.string.String.Insts.CoreCmpPartialEqStr.eq";
    (* file: "Aeneas/Std/Cow.lean", line: 108 *)
    mk_fun
      "alloc::string::{core::cmp::PartialEq<alloc::string::String, str>}::ne"
      "alloc.string.String.Insts.CoreCmpPartialEqStr.ne";
    (* file: "Aeneas/Std/Cow.lean", line: 133 *)
    mk_fun
      "alloc::string::{core::convert::From<alloc::borrow::Cow<'a, str, \
       alloc::string::String>, &'a str>}::from"
      "alloc.borrow.CowStr.from";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 34 *)
    mk_fun
      "alloc::string::{core::convert::From<alloc::string::String, &'0 \
       str>}::from"
      "alloc.string.String.Insts.CoreConvertFromShared0Str.from";
    (* file: "Aeneas/Std/Cow.lean", line: 178 *)
    mk_fun "alloc::string::{core::fmt::Display<alloc::string::String>}::fmt"
      "alloc.string.String.Insts.CoreFmtDisplay.fmt";
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 31 *)
    mk_fun
      "alloc::string::{core::ops::deref::Deref<alloc::string::String, \
       str>}::deref"
      "alloc.string.String.Insts.CoreOpsDerefDerefStr.deref";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 407 *)
    mk_fun "alloc::vec::from_elem" "alloc.vec.from_elem";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 426 *)
    mk_fun "alloc::vec::from_elem_global" "alloc.vec.from_elem_global";
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 92 *)
    mk_fun
      "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>}::map"
      "alloc.vec.into_iter.IntoIter.Insts.CoreIterTraitsIteratorIterator.map";
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 14 *)
    mk_fun
      "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>}::next"
      "alloc.vec.into_iter.IteratorIntoIter.next"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 56 *)
    mk_fun
      "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>}::next_borrowed"
      "alloc.vec.into_iter.IteratorIntoIter.next_borrowed"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 23 *)
    mk_fun
      "alloc::vec::into_iter::{core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>}::size_hint"
      "alloc.vec.into_iter.IteratorIntoIter.size_hint"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 648 *)
    mk_fun
      "alloc::vec::partial_eq::{core::cmp::PartialEq<alloc::vec::Vec<@T>, \
       alloc::vec::Vec<@U>>}::eq"
      "alloc.vec.partial_eq.PartialEqVec.eq"
      ~keep_params:(Some [ true; true; false; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 658 *)
    mk_fun
      "alloc::vec::partial_eq::{core::cmp::PartialEq<alloc::vec::Vec<@T>, \
       alloc::vec::Vec<@U>>}::ne"
      "alloc.vec.partial_eq.PartialEqVec.ne"
      ~keep_params:(Some [ true; true; false; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 193 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::clear" "alloc.vec.Vec.clear"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/VecDedup.lean", line: 23 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::dedup" "alloc.vec.Vec.dedup"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/VecDedup.lean", line: 87 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::dedup_by"
      "alloc.vec.Vec.dedup_by"
      ~keep_params:(Some [ true; false; true ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 443 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::extend_from_slice"
      "alloc.vec.Vec.extend_from_slice"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 201 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::insert" "alloc.vec.Vec.insert"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/VecGenerate.lean", line: 29 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::into_boxed_slice"
      "alloc.vec.Vec.into_boxed_slice"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 101 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::is_empty"
      "alloc.vec.Vec.is_empty"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 88 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::len" "alloc.vec.Vec.len"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 81 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::new" "alloc.vec.Vec.new"
      ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 700 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::pop" "alloc.vec.Vec.pop"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 35 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::pop_borrowed"
      "alloc.vec.Vec.pop_borrowed"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 166 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::push" "alloc.vec.Vec.push"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 27 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::push_borrowed"
      "alloc.vec.Vec.push_borrowed"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 720 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::remove" "alloc.vec.Vec.remove"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 476 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::resize" "alloc.vec.Vec.resize"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/VecGenerate.lean", line: 20 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::resize_with"
      "alloc.vec.Vec.resize_with"
      ~keep_params:(Some [ true; false; true ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 678 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::retain" "alloc.vec.Vec.retain"
      ~keep_params:(Some [ true; false; true ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 687 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::take_all"
      "alloc.vec.Vec.take_all"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 692 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::take_first"
      "alloc.vec.Vec.take_first"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 183 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::truncate"
      "alloc.vec.Vec.truncate"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 440 *)
    mk_fun "alloc::vec::{alloc::vec::Vec<@T>}::with_capacity"
      "alloc.vec.Vec.with_capacity" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 634 *)
    mk_fun "alloc::vec::{core::clone::Clone<alloc::vec::Vec<@T>>}::clone"
      "alloc.vec.CloneVec.clone"
      ~keep_params:(Some [ true; false ])
      ~keep_trait_clauses:(Some [ true; false ]);
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 195 *)
    mk_fun
      "alloc::vec::{core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>}::as_ref"
      "alloc.vec.Vec.as_ref"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 549 *)
    mk_fun
      "alloc::vec::{core::convert::From<Box<[@T]>, alloc::vec::Vec<@T>>}::from"
      "alloc.vec.FromBoxSliceVec.from"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 535 *)
    mk_fun
      "alloc::vec::{core::convert::From<alloc::vec::Vec<@T>, [@T; @N]>}::from"
      "alloc.vec.FromVecArray.from";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 30 *)
    mk_fun "alloc::vec::{core::default::Default<alloc::vec::Vec<@T>>}::default"
      "alloc.vec.Vec.Insts.CoreDefaultDefault.default";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 679 *)
    mk_fun "alloc::vec::{core::fmt::Debug<alloc::vec::Vec<@T>>}::fmt"
      "alloc.vec.DebugVec.fmt"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/IteratorPartition.lean", line: 32 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, \
       &'a @T>}::extend"
      "alloc.vec.Vec.extendShared"
      ~keep_params:(Some [ true; false; true; true ]);
    (* file: "Aeneas/Std/IteratorPartition.lean", line: 23 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, \
       @T>}::extend"
      "alloc.vec.Vec.extend"
      ~keep_params:(Some [ true; false; true; true ]);
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 71 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::FromIterator<alloc::vec::Vec<@T>, \
       @T>}::from_iter"
      "alloc.vec.FromIteratorVec.from_iter";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 471 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::IntoIterator<&'a \
       alloc::vec::Vec<@T>, &'a @T, core::slice::iter::Iter<'a, \
       @T>>}::into_iter"
      "alloc.vec.IntoIteratorSharedVec.into_iter"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 41 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::IntoIterator<&'a mut \
       alloc::vec::Vec<@T>, &'a mut @T, core::slice::iter::IterMut<'a, \
       @T>>}::into_iter"
      "alloc.vec.IntoIteratorMutVec.into_iter"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 45 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::IntoIterator<alloc::vec::Vec<@T>, \
       @T, alloc::vec::into_iter::IntoIter<@T, @A>>}::into_iter"
      "alloc.vec.IntoIteratorVec.into_iter"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 47 *)
    mk_fun
      "alloc::vec::{core::iter::traits::collect::IntoIterator<alloc::vec::Vec<@T>, \
       @T, alloc::vec::into_iter::IntoIter<@T, @A>>}::into_iter_borrowed"
      "alloc.vec.IntoIteratorVec.into_iter_borrowed"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 453 *)
    mk_fun
      "alloc::vec::{core::ops::deref::Deref<alloc::vec::Vec<@T>, [@T]>}::deref"
      "alloc.vec.Vec.deref"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 463 *)
    mk_fun
      "alloc::vec::{core::ops::deref::DerefMut<alloc::vec::Vec<@T>, \
       [@T]>}::deref_mut"
      "alloc.vec.Vec.deref_mut"
      ~keep_params:(Some [ true; false ])
      ~can_fail:false;
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 264 *)
    mk_fun
      "alloc::vec::{core::ops::index::Index<alloc::vec::Vec<@T>, @I, \
       @O>}::index"
      "alloc.vec.Vec.index"
      ~keep_params:(Some [ true; true; false; true ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 270 *)
    mk_fun
      "alloc::vec::{core::ops::index::IndexMut<alloc::vec::Vec<@T>, @I, \
       @O>}::index_mut"
      "alloc.vec.Vec.index_mut"
      ~keep_params:(Some [ true; true; false; true ]);
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 298 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::eq"
      "core.array.equality.SharedSliceArray.eq";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 293 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<&'0 [@T], [@U; @N]>}::ne"
      "core.array.equality.SharedSliceArray.ne";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 283 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<[@T; @N], &'0 [@U]>}::eq"
      "core.array.equality.ArraySharedSlice.eq";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 288 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<[@T; @N], &'0 [@U]>}::ne"
      "core.array.equality.ArraySharedSlice.ne";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 138 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U; @N]>}::eq"
      "core.array.equality.PartialEqArray.eq";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 147 *)
    mk_fun
      "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U; @N]>}::ne"
      "core.array.equality.PartialEqArray.ne";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 270 *)
    mk_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U]>}::eq"
      "core.array.equality.ArraySlice.eq";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 277 *)
    mk_fun "core::array::equality::{core::cmp::PartialEq<[@T; @N], [@U]>}::ne"
      "core.array.equality.ArraySlice.ne";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 257 *)
    mk_fun "core::array::equality::{core::cmp::PartialEq<[@T], [@U; @N]>}::eq"
      "core.array.equality.SliceArray.eq";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 264 *)
    mk_fun "core::array::equality::{core::cmp::PartialEq<[@T], [@U; @N]>}::ne"
      "core.array.equality.SliceArray.ne";
    (* file: "Aeneas/Std/Array/FromFn.lean", line: 20 *)
    mk_fun "core::array::from_fn" "core.array.from_fn";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 562 *)
    mk_fun
      "core::array::iter::{core::iter::traits::collect::IntoIterator<[@T; @N], \
       @T, core::array::iter::IntoIter<@T, @N>>}::into_iter"
      "core.array.iter.IntoIter.into_iter";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 568 *)
    mk_fun
      "core::array::iter::{core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, \
       @N>, @T>}::next"
      "core.array.iter.IntoIter.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 578 *)
    mk_fun
      "core::array::iter::{core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, \
       @N>, @T>}::size_hint"
      "core.array.iter.IntoIter.size_hint";
    (* file: "Aeneas/Std/Array/Array.lean", line: 165 *)
    mk_fun "core::array::repeat" "Array.repeat"
      ~keep_trait_clauses:(Some [ false ]) ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 36 *)
    mk_fun "core::array::{[@T; @N]}::as_mut_slice" "Array.to_slice_mut"
      ~can_fail:false;
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 22 *)
    mk_fun "core::array::{[@T; @N]}::as_slice" "Array.to_slice" ~can_fail:false;
    (* file: "Aeneas/Std/Array/Array.lean", line: 351 *)
    mk_fun "core::array::{core::clone::Clone<[@T; @N]>}::clone"
      "core.array.CloneArray.clone";
    (* file: "Aeneas/Std/Array/Array.lean", line: 365 *)
    mk_fun "core::array::{core::clone::Clone<[@T; @N]>}::clone_from"
      "core.array.CloneArray.clone_from";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 355 *)
    mk_fun "core::array::{core::convert::AsMut<[@T; @N], [@T]>}::as_mut"
      "Array.Insts.CoreConvertAsMutSlice.as_mut";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 348 *)
    mk_fun "core::array::{core::convert::AsRef<[@T; @N], [@T]>}::as_ref"
      "Array.Insts.CoreConvertAsRefSlice.as_ref";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 316 *)
    mk_fun
      "core::array::{core::convert::TryFrom<&'a [@T; @N], &'a [@T], \
       core::array::TryFromSliceError>}::try_from"
      "core.array.TryFromSharedArraySlice.try_from";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 331 *)
    mk_fun
      "core::array::{core::convert::TryFrom<&'a mut [@T; @N], &'a mut [@T], \
       core::array::TryFromSliceError>}::try_from"
      "core.array.TryFromMutArraySlice.try_from";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 296 *)
    mk_fun
      "core::array::{core::convert::TryFrom<[@T; @N], &'0 [@T], \
       core::array::TryFromSliceError>}::try_from"
      "core.array.TryFromArrayCopySlice.try_from";
    (* file: "Aeneas/Std/Array/Array.lean", line: 467 *)
    mk_fun "core::array::{core::default::Default<[@T; 0]>}::default"
      "core.default.DefaultArrayEmpty.default";
    (* file: "Aeneas/Std/Array/Array.lean", line: 451 *)
    mk_fun "core::array::{core::default::Default<[@T; @N]>}::default"
      "core.default.DefaultArray.default";
    (* file: "Aeneas/Std/Array/ArrayDebug.lean", line: 11 *)
    mk_fun "core::array::{core::fmt::Debug<[@T; @N]>}::fmt"
      "core.array.DebugArray.fmt";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 282 *)
    mk_fun
      "core::array::{core::fmt::Debug<core::array::TryFromSliceError>}::fmt"
      "core.array.DebugTryFromSliceError.fmt";
    (* file: "Aeneas/Std/SliceIter.lean", line: 153 *)
    mk_fun
      "core::array::{core::iter::traits::collect::IntoIterator<&'a [@T; @N], \
       &'a @T, core::slice::iter::Iter<'a, @T>>}::into_iter"
      "SharedArray.Insts.CoreIterTraitsCollectIntoIteratorSharedIter.into_iter";
    (* file: "Aeneas/Std/SliceIter.lean", line: 174 *)
    mk_fun
      "core::array::{core::iter::traits::collect::IntoIterator<&'a mut [@T; \
       @N], &'a mut @T, core::slice::iter::IterMut<'a, @T>>}::into_iter"
      "MutAArray.Insts.CoreIterTraitsCollectIntoIteratorMutATIterMut.into_iter";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 97 *)
    mk_fun "core::array::{core::ops::index::Index<[@T; @N], @I, @O>}::index"
      "core.array.Array.index";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 103 *)
    mk_fun
      "core::array::{core::ops::index::IndexMut<[@T; @N], @I, @O>}::index_mut"
      "core.array.Array.index_mut";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 122 *)
    mk_fun "core::bool::{bool}::then" "core.bool.Bool.then";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 31 *)
    mk_fun "core::bool::{bool}::then_some" "core.bool.Bool.then_some";
    (* file: "Aeneas/Std/Core/Borrow.lean", line: 17 *)
    mk_fun "core::borrow::{core::borrow::Borrow<@T, @T>}::borrow"
      "core.borrow.Borrow.Blanket.borrow";
    (* file: "Aeneas/Std/LazyCell.lean", line: 24 *)
    mk_fun "core::cell::lazy::{core::cell::lazy::LazyCell<@T, @F>}::new"
      "core.cell.lazy.LazyCell.new";
    (* file: "Aeneas/Std/LazyCell.lean", line: 29 *)
    mk_fun
      "core::cell::lazy::{core::ops::deref::Deref<core::cell::lazy::LazyCell<@T, \
       @F>, @T>}::deref"
      "core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref.deref";
    (* file: "Aeneas/Std/CharDigit.lean", line: 24 *)
    mk_fun "core::char::convert::{core::convert::From<char, u8>}::from"
      "core.char.convert.FromCharU8.from";
    (* file: "Aeneas/Std/CharDigit.lean", line: 57 *)
    mk_fun "core::char::methods::{char}::to_digit"
      "core.char.methods.Char.to_digit";
    (* file: "Aeneas/Std/Core/Core.lean", line: 115 *)
    mk_fun "core::clone::impls::{core::clone::Clone<&'0 @T>}::clone"
      "core.clone.impls.CloneShared.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 124 *)
    mk_fun "core::clone::{core::clone::Clone<()>}::clone"
      "core.clone.CloneUnit.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 132 *)
    mk_fun "core::clone::{core::clone::Clone<(@A)>}::clone"
      "core.clone.CloneTuple1.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 146 *)
    mk_fun "core::clone::{core::clone::Clone<(@A, @B)>}::clone"
      "core.clone.CloneTuple2.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 164 *)
    mk_fun "core::clone::{core::clone::Clone<(@A, @B, @C)>}::clone"
      "core.clone.CloneTuple3.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 187 *)
    mk_fun "core::clone::{core::clone::Clone<(@A, @B, @C, @D)>}::clone"
      "core.clone.CloneTuple4.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 213 *)
    mk_fun "core::clone::{core::clone::Clone<(@A, @B, @C, @D, @E)>}::clone"
      "core.clone.CloneTuple5.clone";
    (* file: "Aeneas/Std/Core/Core.lean", line: 242 *)
    mk_fun "core::clone::{core::clone::Clone<(@A, @B, @C, @D, @E, @F)>}::clone"
      "core.clone.CloneTuple6.clone";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 23 *)
    mk_fun "core::cmp::Eq::assert_fields_are_eq"
      "core.cmp.Eq.assert_fields_are_eq.default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 201 *)
    mk_fun "core::cmp::Ord::clamp" "core.cmp.Ord.clamp.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 182 *)
    mk_fun "core::cmp::Ord::max" "core.cmp.Ord.max.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 191 *)
    mk_fun "core::cmp::Ord::min" "core.cmp.Ord.min.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 33 *)
    mk_fun "core::cmp::PartialEq::ne" "core.cmp.PartialEq.ne.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 142 *)
    mk_fun "core::cmp::PartialOrd::ge" "core.cmp.PartialOrd.ge.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 130 *)
    mk_fun "core::cmp::PartialOrd::gt" "core.cmp.PartialOrd.gt.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 118 *)
    mk_fun "core::cmp::PartialOrd::le" "core.cmp.PartialOrd.le.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 106 *)
    mk_fun "core::cmp::PartialOrd::lt" "core.cmp.PartialOrd.lt.trait_default";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 233 *)
    mk_fun "core::cmp::impls::{core::cmp::Ord<()>}::cmp"
      "core.cmp.impls.OrdUnit.cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 301 *)
    mk_fun "core::cmp::impls::{core::cmp::Ord<bool>}::cmp"
      "core.cmp.impls.OrdBool.cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 308 *)
    mk_fun "core::cmp::impls::{core::cmp::Ord<bool>}::min"
      "core.cmp.impls.OrdBool.min";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 245 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<&'a @A, &'b @B>}::eq"
      "core.cmp.impls.PartialEqShared.eq";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 250 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<&'a @A, &'b @B>}::ne"
      "core.cmp.impls.PartialEqShared.ne";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 217 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<(), ()>}::eq"
      "core.cmp.impls.PartialEqUnit.eq";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 220 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<(), ()>}::ne"
      "core.cmp.impls.PartialEqUnit.ne";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 237 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<bool, bool>}::eq"
      "core.cmp.impls.PartialEqBool.eq";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 298 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialEq<bool, bool>}::ne"
      "core.cmp.impls.PartialEqBool.ne";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 282 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<&'a @A, &'b @B>}::ge"
      "core.cmp.impls.PartialOrdShared.ge";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 277 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<&'a @A, &'b @B>}::gt"
      "core.cmp.impls.PartialOrdShared.gt";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 272 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<&'a @A, &'b @B>}::le"
      "core.cmp.impls.PartialOrdShared.le";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 267 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<&'a @A, &'b @B>}::lt"
      "core.cmp.impls.PartialOrdShared.lt";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 262 *)
    mk_fun
      "core::cmp::impls::{core::cmp::PartialOrd<&'a @A, &'b @B>}::partial_cmp"
      "core.cmp.impls.PartialOrdShared.partial_cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 229 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<(), ()>}::partial_cmp"
      "core.cmp.impls.PartialOrdUnit.partial_cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 304 *)
    mk_fun "core::cmp::impls::{core::cmp::PartialOrd<bool, bool>}::partial_cmp"
      "core.cmp.impls.PartialOrdBool.partial_cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 212 *)
    mk_fun "core::cmp::max" "core.cmp.max";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 207 *)
    mk_fun "core::cmp::min" "core.cmp.min";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 106 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_eq" "core.cmp.Ordering.is_eq";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 121 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_ge" "core.cmp.Ordering.is_ge";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 115 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_gt" "core.cmp.Ordering.is_gt";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 118 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_le" "core.cmp.Ordering.is_le";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 112 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_lt" "core.cmp.Ordering.is_lt";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 109 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::is_ne" "core.cmp.Ordering.is_ne";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 125 *)
    mk_fun "core::cmp::{core::cmp::Ordering}::then_with"
      "core.cmp.Ordering.then_with";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 827 *)
    mk_fun
      "core::convert::num::ptr_try_from_impls::{core::convert::TryFrom<u32, \
       usize, core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.ptr_try_from_impls.TryFromU32Usize.try_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 233 *)
    mk_fun
      "core::convert::num::ptr_try_from_impls::{core::convert::TryFrom<usize, \
       u32, core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.ptr_try_from_impls.TryFromUsizeU32.try_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 77 *)
    mk_fun
      "core::convert::num::ptr_try_from_impls::{core::convert::TryFrom<usize, \
       u64, core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.ptr_try_from_impls.TryFromUsizeU64.try_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 200 *)
    mk_fun "core::convert::num::{core::convert::From<i128, u16>}::from"
      "core.convert.num.FromI128U16.from";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 10 *)
    mk_fun "core::convert::num::{core::convert::From<i128, u32>}::from"
      "core.convert.num.FromI128U32.from" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 26 *)
    mk_fun "core::convert::num::{core::convert::From<i128, u64>}::from"
      "core.convert.num.FromI128U64.from" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 197 *)
    mk_fun "core::convert::num::{core::convert::From<i64, u16>}::from"
      "core.convert.num.FromI64U16.from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 180 *)
    mk_fun "core::convert::num::{core::convert::From<i64, u32>}::from"
      "core.convert.num.FromI64U32.from" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 71 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<i32, i128, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromI32I128.try_from";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 540 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<i32, i64, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromI32I64.try_from";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 97 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<i64, u64, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromI64U64.try_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 140 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<u16, u32, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromU16U32.try_from";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 617 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<u32, i64, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromU32I64.try_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 134 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<u32, u64, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromU32U64.try_from";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 43 *)
    mk_fun
      "core::convert::num::{core::convert::TryFrom<u64, i128, \
       core::num::error::TryFromIntError>}::try_from"
      "core.convert.num.TryFromU64I128.try_from";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 224 *)
    mk_fun "core::convert::{core::convert::AsRef<&'0 @T, @U>}::as_ref"
      "core.convert.AsRefShared.as_ref";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 208 *)
    mk_fun "core::convert::{core::convert::AsRef<[@T], [@T]>}::as_ref"
      "core.convert.AsRefSlice.as_ref";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 60 *)
    mk_fun "core::convert::{core::convert::AsRef<str, str>}::as_ref"
      "core.convert.AsRefStr.as_ref";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 31 *)
    mk_fun "core::convert::{core::convert::From<@T, @T>}::from"
      "core.convert.FromSame.from" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Convert.lean", line: 16 *)
    mk_fun "core::convert::{core::convert::Into<@T, @U>}::into"
      "core.convert.IntoFrom.into";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 43 *)
    mk_fun "core::convert::{core::convert::TryInto<@T, @U, @Error>}::try_into"
      "core.convert.TryInto.Blanket.try_into";
    (* file: "Aeneas/Std/Core/Arch.lean", line: 384 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_add_epi16"
      "core.core_arch.x86.avx2._mm256_add_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 388 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_add_epi32"
      "core.core_arch.x86.avx2._mm256_add_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 392 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_add_epi64"
      "core.core_arch.x86.avx2._mm256_add_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 380 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_add_epi8"
      "core.core_arch.x86.avx2._mm256_add_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 534 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_alignr_epi8"
      "core.core_arch.x86.avx2._mm256_alignr_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 364 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_and_si256"
      "core.core_arch.x86.avx2._mm256_and_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 376 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_andnot_si256"
      "core.core_arch.x86.avx2._mm256_andnot_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 538 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_blend_epi16"
      "core.core_arch.x86.avx2._mm256_blend_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 425 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi16"
      "core.core_arch.x86.avx2._mm256_cmpeq_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 430 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi32"
      "core.core_arch.x86.avx2._mm256_cmpeq_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 435 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi64"
      "core.core_arch.x86.avx2._mm256_cmpeq_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 420 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpeq_epi8"
      "core.core_arch.x86.avx2._mm256_cmpeq_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 445 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi16"
      "core.core_arch.x86.avx2._mm256_cmpgt_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 450 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi32"
      "core.core_arch.x86.avx2._mm256_cmpgt_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 455 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi64"
      "core.core_arch.x86.avx2._mm256_cmpgt_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 440 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cmpgt_epi8"
      "core.core_arch.x86.avx2._mm256_cmpgt_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 481 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_cvtepu8_epi32"
      "core.core_arch.x86.avx2._mm256_cvtepu8_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 476 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_extracti128_si256"
      "core.core_arch.x86.avx2._mm256_extracti128_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 460 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_movemask_epi8"
      "core.core_arch.x86.avx2._mm256_movemask_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 412 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_mullo_epi16"
      "core.core_arch.x86.avx2._mm256_mullo_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 416 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_mullo_epi32"
      "core.core_arch.x86.avx2._mm256_mullo_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 368 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_or_si256"
      "core.core_arch.x86.avx2._mm256_or_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 468 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_shuffle_epi32"
      "core.core_arch.x86.avx2._mm256_shuffle_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 464 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_shuffle_epi8"
      "core.core_arch.x86.avx2._mm256_shuffle_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 486 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_slli_epi16"
      "core.core_arch.x86.avx2._mm256_slli_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 491 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_slli_epi32"
      "core.core_arch.x86.avx2._mm256_slli_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 496 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_slli_epi64"
      "core.core_arch.x86.avx2._mm256_slli_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 501 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_slli_si256"
      "core.core_arch.x86.avx2._mm256_slli_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 506 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_srli_epi16"
      "core.core_arch.x86.avx2._mm256_srli_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 511 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_srli_epi32"
      "core.core_arch.x86.avx2._mm256_srli_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 516 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_srli_epi64"
      "core.core_arch.x86.avx2._mm256_srli_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 521 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_srli_si256"
      "core.core_arch.x86.avx2._mm256_srli_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 400 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_sub_epi16"
      "core.core_arch.x86.avx2._mm256_sub_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 404 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_sub_epi32"
      "core.core_arch.x86.avx2._mm256_sub_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 408 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_sub_epi64"
      "core.core_arch.x86.avx2._mm256_sub_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 396 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_sub_epi8"
      "core.core_arch.x86.avx2._mm256_sub_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 530 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_unpackhi_epi64"
      "core.core_arch.x86.avx2._mm256_unpackhi_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 526 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_unpacklo_epi64"
      "core.core_arch.x86.avx2._mm256_unpacklo_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 372 *)
    mk_fun "core::core_arch::x86::avx2::_mm256_xor_si256"
      "core.core_arch.x86.avx2._mm256_xor_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 472 *)
    mk_fun "core::core_arch::x86::avx::_mm256_castsi256_si128"
      "core.core_arch.x86.avx._mm256_castsi256_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 338 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set1_epi16"
      "core.core_arch.x86.avx._mm256_set1_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 342 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set1_epi32"
      "core.core_arch.x86.avx._mm256_set1_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 346 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set1_epi64x"
      "core.core_arch.x86.avx._mm256_set1_epi64x" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 334 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set1_epi8"
      "core.core_arch.x86.avx._mm256_set1_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 350 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set_epi32"
      "core.core_arch.x86.avx._mm256_set_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 360 *)
    mk_fun "core::core_arch::x86::avx::_mm256_set_epi64x"
      "core.core_arch.x86.avx._mm256_set_epi64x" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 355 *)
    mk_fun "core::core_arch::x86::avx::_mm256_setr_epi32"
      "core.core_arch.x86.avx._mm256_setr_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 330 *)
    mk_fun "core::core_arch::x86::avx::_mm256_setzero_si256"
      "core.core_arch.x86.avx._mm256_setzero_si256" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 172 *)
    mk_fun "core::core_arch::x86::sse2::_mm_add_epi16"
      "core.core_arch.x86.sse2._mm_add_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 176 *)
    mk_fun "core::core_arch::x86::sse2::_mm_add_epi32"
      "core.core_arch.x86.sse2._mm_add_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 180 *)
    mk_fun "core::core_arch::x86::sse2::_mm_add_epi64"
      "core.core_arch.x86.sse2._mm_add_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 168 *)
    mk_fun "core::core_arch::x86::sse2::_mm_add_epi8"
      "core.core_arch.x86.sse2._mm_add_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 152 *)
    mk_fun "core::core_arch::x86::sse2::_mm_and_si128"
      "core.core_arch.x86.sse2._mm_and_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 164 *)
    mk_fun "core::core_arch::x86::sse2::_mm_andnot_si128"
      "core.core_arch.x86.sse2._mm_andnot_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 212 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi16"
      "core.core_arch.x86.sse2._mm_cmpeq_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 217 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi32"
      "core.core_arch.x86.sse2._mm_cmpeq_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 208 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpeq_epi8"
      "core.core_arch.x86.sse2._mm_cmpeq_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 231 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi16"
      "core.core_arch.x86.sse2._mm_cmpgt_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 236 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi32"
      "core.core_arch.x86.sse2._mm_cmpgt_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 227 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cmpgt_epi8"
      "core.core_arch.x86.sse2._mm_cmpgt_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 262 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cvtsi128_si32"
      "core.core_arch.x86.sse2._mm_cvtsi128_si32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 258 *)
    mk_fun "core::core_arch::x86::sse2::_mm_cvtsi32_si128"
      "core.core_arch.x86.sse2._mm_cvtsi32_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 246 *)
    mk_fun "core::core_arch::x86::sse2::_mm_movemask_epi8"
      "core.core_arch.x86.sse2._mm_movemask_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 200 *)
    mk_fun "core::core_arch::x86::sse2::_mm_mullo_epi16"
      "core.core_arch.x86.sse2._mm_mullo_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 156 *)
    mk_fun "core::core_arch::x86::sse2::_mm_or_si128"
      "core.core_arch.x86.sse2._mm_or_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 128 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set1_epi16"
      "core.core_arch.x86.sse2._mm_set1_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 132 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set1_epi32"
      "core.core_arch.x86.sse2._mm_set1_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 136 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set1_epi64x"
      "core.core_arch.x86.sse2._mm_set1_epi64x" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 124 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set1_epi8"
      "core.core_arch.x86.sse2._mm_set1_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 140 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set_epi32"
      "core.core_arch.x86.sse2._mm_set_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 148 *)
    mk_fun "core::core_arch::x86::sse2::_mm_set_epi64x"
      "core.core_arch.x86.sse2._mm_set_epi64x" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 144 *)
    mk_fun "core::core_arch::x86::sse2::_mm_setr_epi32"
      "core.core_arch.x86.sse2._mm_setr_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 120 *)
    mk_fun "core::core_arch::x86::sse2::_mm_setzero_si128"
      "core.core_arch.x86.sse2._mm_setzero_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 254 *)
    mk_fun "core::core_arch::x86::sse2::_mm_shuffle_epi32"
      "core.core_arch.x86.sse2._mm_shuffle_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 274 *)
    mk_fun "core::core_arch::x86::sse2::_mm_slli_epi16"
      "core.core_arch.x86.sse2._mm_slli_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 279 *)
    mk_fun "core::core_arch::x86::sse2::_mm_slli_epi32"
      "core.core_arch.x86.sse2._mm_slli_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 284 *)
    mk_fun "core::core_arch::x86::sse2::_mm_slli_epi64"
      "core.core_arch.x86.sse2._mm_slli_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 289 *)
    mk_fun "core::core_arch::x86::sse2::_mm_slli_si128"
      "core.core_arch.x86.sse2._mm_slli_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 294 *)
    mk_fun "core::core_arch::x86::sse2::_mm_srli_epi16"
      "core.core_arch.x86.sse2._mm_srli_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 299 *)
    mk_fun "core::core_arch::x86::sse2::_mm_srli_epi32"
      "core.core_arch.x86.sse2._mm_srli_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 304 *)
    mk_fun "core::core_arch::x86::sse2::_mm_srli_epi64"
      "core.core_arch.x86.sse2._mm_srli_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 309 *)
    mk_fun "core::core_arch::x86::sse2::_mm_srli_si128"
      "core.core_arch.x86.sse2._mm_srli_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 188 *)
    mk_fun "core::core_arch::x86::sse2::_mm_sub_epi16"
      "core.core_arch.x86.sse2._mm_sub_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 192 *)
    mk_fun "core::core_arch::x86::sse2::_mm_sub_epi32"
      "core.core_arch.x86.sse2._mm_sub_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 196 *)
    mk_fun "core::core_arch::x86::sse2::_mm_sub_epi64"
      "core.core_arch.x86.sse2._mm_sub_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 184 *)
    mk_fun "core::core_arch::x86::sse2::_mm_sub_epi8"
      "core.core_arch.x86.sse2._mm_sub_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 318 *)
    mk_fun "core::core_arch::x86::sse2::_mm_unpackhi_epi64"
      "core.core_arch.x86.sse2._mm_unpackhi_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 314 *)
    mk_fun "core::core_arch::x86::sse2::_mm_unpacklo_epi64"
      "core.core_arch.x86.sse2._mm_unpacklo_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 160 *)
    mk_fun "core::core_arch::x86::sse2::_mm_xor_si128"
      "core.core_arch.x86.sse2._mm_xor_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 326 *)
    mk_fun "core::core_arch::x86::sse41::_mm_blend_epi16"
      "core.core_arch.x86.sse41._mm_blend_epi16" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 222 *)
    mk_fun "core::core_arch::x86::sse41::_mm_cmpeq_epi64"
      "core.core_arch.x86.sse41._mm_cmpeq_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 204 *)
    mk_fun "core::core_arch::x86::sse41::_mm_mullo_epi32"
      "core.core_arch.x86.sse41._mm_mullo_epi32" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 241 *)
    mk_fun "core::core_arch::x86::sse42::_mm_cmpgt_epi64"
      "core.core_arch.x86.sse42._mm_cmpgt_epi64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 322 *)
    mk_fun "core::core_arch::x86::ssse3::_mm_alignr_epi8"
      "core.core_arch.x86.ssse3._mm_alignr_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 250 *)
    mk_fun "core::core_arch::x86::ssse3::_mm_shuffle_epi8"
      "core.core_arch.x86.ssse3._mm_shuffle_epi8" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 270 *)
    mk_fun "core::core_arch::x86_64::sse2::_mm_cvtsi128_si64"
      "core.core_arch.x86_64.sse2._mm_cvtsi128_si64" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Arch.lean", line: 266 *)
    mk_fun "core::core_arch::x86_64::sse2::_mm_cvtsi64_si128"
      "core.core_arch.x86_64.sse2._mm_cvtsi64_si128" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Default.lean", line: 12 *)
    mk_fun "core::default::{core::default::Default<bool>}::default"
      "core.default.DefaultBool.default";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 58 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<i128>}::fmt"
      "core.fmt.num.imp.DisplayI128.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 43 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<i16>}::fmt"
      "core.fmt.num.imp.DisplayI16.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 48 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<i32>}::fmt"
      "core.fmt.num.imp.DisplayI32.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 53 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<i64>}::fmt"
      "core.fmt.num.imp.DisplayI64.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 38 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<i8>}::fmt"
      "core.fmt.num.imp.DisplayI8.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 63 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<isize>}::fmt"
      "core.fmt.num.imp.DisplayIsize.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 28 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<u128>}::fmt"
      "core.fmt.num.imp.DisplayU128.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 13 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<u16>}::fmt"
      "core.fmt.num.imp.DisplayU16.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 18 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<u32>}::fmt"
      "core.fmt.num.imp.DisplayU32.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 23 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<u64>}::fmt"
      "core.fmt.num.imp.DisplayU64.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 8 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<u8>}::fmt"
      "core.fmt.num.imp.DisplayU8.fmt";
    (* file: "Aeneas/Std/Scalar/Display.lean", line: 33 *)
    mk_fun "core::fmt::num::imp::{core::fmt::Display<usize>}::fmt"
      "core.fmt.num.imp.DisplayUsize.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 104 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<i128>}::fmt"
      "core.fmt.num.DebugI128.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 86 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<i16>}::fmt"
      "core.fmt.num.DebugI16.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 92 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<i32>}::fmt"
      "core.fmt.num.DebugI32.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 98 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<i64>}::fmt"
      "core.fmt.num.DebugI64.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 80 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<i8>}::fmt"
      "core.fmt.num.DebugI8.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 110 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<isize>}::fmt"
      "core.fmt.num.DebugIsize.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 38 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<u128>}::fmt"
      "core.fmt.num.DebugU128.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 20 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<u16>}::fmt"
      "core.fmt.num.DebugU16.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 26 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<u32>}::fmt"
      "core.fmt.num.DebugU32.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 32 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<u64>}::fmt"
      "core.fmt.num.DebugU64.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 14 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<u8>}::fmt"
      "core.fmt.num.DebugU8.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 44 *)
    mk_fun "core::fmt::num::{core::fmt::Debug<usize>}::fmt"
      "core.fmt.num.DebugUsize.fmt";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 8 *)
    mk_fun "core::fmt::num::{core::fmt::LowerHex<u16>}::fmt"
      "core.fmt.num.LowerHexU16.fmt";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 241 *)
    mk_fun "core::fmt::num::{core::fmt::LowerHex<u64>}::fmt"
      "core.fmt.LowerHexU64.format";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 64 *)
    mk_fun "core::fmt::rt::{core::fmt::rt::Argument<'0>}::new_debug"
      "core.fmt.rt.Argument.new_debug";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 188 *)
    mk_fun "core::fmt::rt::{core::fmt::rt::Argument<'0>}::new_display"
      "core.fmt.rt.Argument.new_display";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 78 *)
    mk_fun "core::fmt::rt::{core::fmt::rt::Argument<'0>}::new_lower_hex"
      "core.fmt.rt.Argument.new_lower_hex";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 55 *)
    mk_fun "core::fmt::{core::fmt::Arguments<'a>}::from_str"
      "core.fmt.Arguments.from_str";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 58 *)
    mk_fun "core::fmt::{core::fmt::Arguments<'a>}::new" "core.fmt.Arguments.new";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 98 *)
    mk_fun "core::fmt::{core::fmt::Debug<&'0 @T>}::fmt"
      "core.fmt.DebugShared.fmt";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 110 *)
    mk_fun "core::fmt::{core::fmt::Debug<()>}::fmt" "core.fmt.DebugUnit.fmt";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 104 *)
    mk_fun "core::fmt::{core::fmt::Debug<bool>}::fmt" "core.fmt.DebugBool.fmt";
    (* file: "Aeneas/Std/Cow.lean", line: 187 *)
    mk_fun "core::fmt::{core::fmt::Display<&'0 @T>}::fmt"
      "core.fmt.DisplayShared.fmt";
    (* file: "Aeneas/Std/Cow.lean", line: 170 *)
    mk_fun "core::fmt::{core::fmt::Display<str>}::fmt"
      "Str.Insts.CoreFmtDisplay.fmt";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 127 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_field1_finish"
      "core.fmt.Formatter.debug_struct_field1_finish";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 134 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_field2_finish"
      "core.fmt.Formatter.debug_struct_field2_finish";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 142 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_field3_finish"
      "core.fmt.Formatter.debug_struct_field3_finish";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 151 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_field4_finish"
      "core.fmt.Formatter.debug_struct_field4_finish";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 161 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_field5_finish"
      "core.fmt.Formatter.debug_struct_field5_finish";
    (* file: "Aeneas/Std/Core/FmtWithSlice.lean", line: 9 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::debug_struct_fields_finish"
      "core.fmt.Formatter.debug_struct_fields_finish";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 91 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::write_fmt"
      "core.fmt.Formatter.write_fmt";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 85 *)
    mk_fun "core::fmt::{core::fmt::Formatter<'a>}::write_str"
      "core.fmt.Formatter.write_str";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 12 *)
    mk_fun "core::hint::must_use" "core.hint.must_use";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 14 *)
    mk_fun "core::hint::select_unpredictable" "core.hint.select_unpredictable";
    (* file: "Aeneas/Std/Core/Discriminant.lean", line: 28 *)
    mk_fun "core::intrinsics::discriminant_value"
      "core.intrinsics.discriminant_value";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 475 *)
    mk_fun "core::intrinsics::slice_prefix_mismatch"
      "core.intrinsics.slice_prefix_mismatch";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 375 *)
    mk_fun
      "core::iter::adapters::chain::{core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, \
       @B>, @Clause0_Item>}::next"
      "core.iter.adapters.chain.Chain.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 396 *)
    mk_fun
      "core::iter::adapters::chain::{core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, \
       @B>, @Clause0_Item>}::size_hint"
      "core.iter.adapters.chain.Chain.size_hint";
    (* file: "Aeneas/Std/IteratorCopied.lean", line: 20 *)
    mk_fun
      "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, \
       @T>}::next"
      "core.iter.adapters.copied.IteratorCopied.next";
    (* file: "Aeneas/Std/IteratorCopied.lean", line: 29 *)
    mk_fun
      "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, \
       @T>}::size_hint"
      "core.iter.adapters.copied.IteratorCopied.size_hint";
    (* file: "Aeneas/Std/IteratorTryFold.lean", line: 31 *)
    mk_fun
      "core::iter::adapters::copied::{core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, \
       @T>}::try_fold"
      "core.iter.adapters.copied.IteratorCopied.try_fold";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 556 *)
    mk_fun
      "core::iter::adapters::enumerate::{core::iter::traits::iterator::Iterator<core::iter::adapters::enumerate::Enumerate<@I>, \
       (usize, @Clause0_Item)>}::next"
      "core.iter.adapters.enumerate.IteratorEnumerate.next";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 570 *)
    mk_fun
      "core::iter::adapters::enumerate::{core::iter::traits::iterator::Iterator<core::iter::adapters::enumerate::Enumerate<@I>, \
       (usize, @Clause0_Item)>}::size_hint"
      "core.iter.adapters.enumerate.IteratorEnumerate.size_hint";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 437 *)
    mk_fun
      "core::iter::adapters::filter::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, \
       @P>, @Clause0_Item>}::next"
      "core.iter.adapters.filter.Filter.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 453 *)
    mk_fun
      "core::iter::adapters::filter::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, \
       @P>, @Clause0_Item>}::size_hint"
      "core.iter.adapters.filter.Filter.size_hint";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 164 *)
    mk_fun
      "core::iter::adapters::filter_map::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, \
       @F>, @B>}::next"
      "core.iter.adapters.filter_map.FilterMap.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 182 *)
    mk_fun
      "core::iter::adapters::filter_map::{core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, \
       @F>, @B>}::size_hint"
      "core.iter.adapters.filter_map.FilterMap.size_hint";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 750 *)
    mk_fun
      "core::iter::adapters::flatten::{core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::FlatMap<@I, \
       @U, @F, @B, @J>, @B>}::next"
      "core.iter.adapters.flatten.FlatMap.next";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 59 *)
    mk_fun
      "core::iter::adapters::flatten::{core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::Flatten<@I, \
       @A, @B, @J>, @B>}::next"
      "core.iter.adapters.flatten.Flatten.next";
    (* file: "Aeneas/Std/IteratorClone.lean", line: 22 *)
    mk_fun
      "core::iter::adapters::map::{core::clone::Clone<core::iter::adapters::map::Map<@I, \
       @F>>}::clone"
      "core.iter.adapters.map.Map.clone";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 215 *)
    mk_fun
      "core::iter::adapters::map::{core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, \
       @F>, @B>}::next"
      "core.iter.adapters.map.Map.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 229 *)
    mk_fun
      "core::iter::adapters::map::{core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, \
       @F>, @B>}::size_hint"
      "core.iter.adapters.map.Map.size_hint";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 49 *)
    mk_fun
      "core::iter::adapters::peekable::{core::iter::adapters::peekable::Peekable<@I, \
       @Clause0_Item>}::next_if"
      "core.iter.adapters.peekable.Peekable.next_if";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 36 *)
    mk_fun
      "core::iter::adapters::peekable::{core::iter::adapters::peekable::Peekable<@I, \
       @Clause0_Item>}::peek"
      "core.iter.adapters.peekable.Peekable.peek";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 24 *)
    mk_fun
      "core::iter::adapters::peekable::{core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, \
       @Clause0_Item>, @Clause0_Item>}::next"
      "core.iter.adapters.peekable.Peekable.next";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 64 *)
    mk_fun
      "core::iter::adapters::peekable::{core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, \
       @Clause0_Item>, @Clause0_Item>}::size_hint"
      "core.iter.adapters.peekable.Peekable.size_hint";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 838 *)
    mk_fun
      "core::iter::adapters::rev::{core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, \
       @Clause0_Clause0_Item>}::find"
      "core.iter.adapters.rev.Rev.Insts.CoreIterTraitsIteratorIterator.find";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 1014 *)
    mk_fun
      "core::iter::adapters::rev::{core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, \
       @Clause0_Clause0_Item>}::next"
      "core.iter.adapters.rev.Rev.Insts.CoreIterTraitsIteratorIterator.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 491 *)
    mk_fun
      "core::iter::adapters::rev::{core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, \
       @Clause0_Clause0_Item>}::size_hint"
      "core.iter.adapters.rev.Rev.size_hint";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 154 *)
    mk_fun
      "core::iter::adapters::step_by::{core::iter::traits::iterator::Iterator<core::iter::adapters::step_by::StepBy<@I>, \
       @Clause0_Item>}::next"
      "core.iter.adapters.step_by.IteratorStepBy.next";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 598 *)
    mk_fun
      "core::iter::adapters::take::{core::iter::traits::iterator::Iterator<core::iter::adapters::take::Take<@I>, \
       @Clause0_Item>}::next"
      "core.iter.adapters.take.IteratorTake.next";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 612 *)
    mk_fun
      "core::iter::adapters::take::{core::iter::traits::iterator::Iterator<core::iter::adapters::take::Take<@I>, \
       @Clause0_Item>}::size_hint"
      "core.iter.adapters.take.IteratorTake.size_hint";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 951 *)
    mk_fun
      "core::iter::adapters::take_while::{core::iter::traits::iterator::Iterator<core::iter::adapters::take_while::TakeWhile<@I, \
       @P>, @Clause0_Item>}::next"
      "core.iter.adapters.take_while.TakeWhile.Insts.CoreIterTraitsIteratorIterator.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 507 *)
    mk_fun
      "core::iter::adapters::take_while::{core::iter::traits::iterator::Iterator<core::iter::adapters::take_while::TakeWhile<@I, \
       @P>, @Clause0_Item>}::size_hint"
      "core.iter.adapters.take_while.TakeWhile.size_hint";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 718 *)
    mk_fun
      "core::iter::adapters::zip::{core::iter::traits::iterator::Iterator<core::iter::adapters::zip::Zip<@A, \
       @B>, (@Clause0_Item, @Clause1_Item)>}::next"
      "core.iter.adapters.zip.Zip.Insts.CoreIterTraitsIteratorIteratorPair.next";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 542 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i128>}::backward_checked"
      "core.iter.range.StepI128.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 546 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i128>}::backward_overflowing"
      "core.iter.range.StepI128.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 540 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i128>}::forward_checked"
      "core.iter.range.StepI128.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 544 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i128>}::forward_overflowing"
      "core.iter.range.StepI128.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 538 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i128>}::steps_between"
      "core.iter.range.StepI128.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 503 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i16>}::backward_checked"
      "core.iter.range.StepI16.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 507 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i16>}::backward_overflowing"
      "core.iter.range.StepI16.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 501 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i16>}::forward_checked"
      "core.iter.range.StepI16.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 505 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i16>}::forward_overflowing"
      "core.iter.range.StepI16.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 499 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i16>}::steps_between"
      "core.iter.range.StepI16.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 516 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i32>}::backward_checked"
      "core.iter.range.StepI32.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 520 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i32>}::backward_overflowing"
      "core.iter.range.StepI32.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 514 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i32>}::forward_checked"
      "core.iter.range.StepI32.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 518 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i32>}::forward_overflowing"
      "core.iter.range.StepI32.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 512 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i32>}::steps_between"
      "core.iter.range.StepI32.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 529 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i64>}::backward_checked"
      "core.iter.range.StepI64.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 533 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i64>}::backward_overflowing"
      "core.iter.range.StepI64.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 527 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i64>}::forward_checked"
      "core.iter.range.StepI64.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 531 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i64>}::forward_overflowing"
      "core.iter.range.StepI64.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 525 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i64>}::steps_between"
      "core.iter.range.StepI64.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 490 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i8>}::backward_checked"
      "core.iter.range.StepI8.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 494 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i8>}::backward_overflowing"
      "core.iter.range.StepI8.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 488 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i8>}::forward_checked"
      "core.iter.range.StepI8.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 492 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<i8>}::forward_overflowing"
      "core.iter.range.StepI8.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 486 *)
    mk_fun "core::iter::range::{core::iter::range::Step<i8>}::steps_between"
      "core.iter.range.StepI8.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 477 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<isize>}::backward_checked"
      "core.iter.range.StepIsize.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 481 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<isize>}::backward_overflowing"
      "core.iter.range.StepIsize.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 475 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<isize>}::forward_checked"
      "core.iter.range.StepIsize.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 479 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<isize>}::forward_overflowing"
      "core.iter.range.StepIsize.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 473 *)
    mk_fun "core::iter::range::{core::iter::range::Step<isize>}::steps_between"
      "core.iter.range.StepIsize.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 464 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u128>}::backward_checked"
      "core.iter.range.StepU128.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 468 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u128>}::backward_overflowing"
      "core.iter.range.StepU128.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 462 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u128>}::forward_checked"
      "core.iter.range.StepU128.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 466 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u128>}::forward_overflowing"
      "core.iter.range.StepU128.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 460 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u128>}::steps_between"
      "core.iter.range.StepU128.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 425 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u16>}::backward_checked"
      "core.iter.range.StepU16.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 429 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u16>}::backward_overflowing"
      "core.iter.range.StepU16.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 423 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u16>}::forward_checked"
      "core.iter.range.StepU16.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 427 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u16>}::forward_overflowing"
      "core.iter.range.StepU16.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 421 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u16>}::steps_between"
      "core.iter.range.StepU16.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 438 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u32>}::backward_checked"
      "core.iter.range.StepU32.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 442 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u32>}::backward_overflowing"
      "core.iter.range.StepU32.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 436 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u32>}::forward_checked"
      "core.iter.range.StepU32.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 440 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u32>}::forward_overflowing"
      "core.iter.range.StepU32.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 434 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u32>}::steps_between"
      "core.iter.range.StepU32.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 451 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u64>}::backward_checked"
      "core.iter.range.StepU64.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 455 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u64>}::backward_overflowing"
      "core.iter.range.StepU64.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 449 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u64>}::forward_checked"
      "core.iter.range.StepU64.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 453 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u64>}::forward_overflowing"
      "core.iter.range.StepU64.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 447 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u64>}::steps_between"
      "core.iter.range.StepU64.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 412 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u8>}::backward_checked"
      "core.iter.range.StepU8.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 416 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u8>}::backward_overflowing"
      "core.iter.range.StepU8.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 410 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u8>}::forward_checked"
      "core.iter.range.StepU8.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 414 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<u8>}::forward_overflowing"
      "core.iter.range.StepU8.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 408 *)
    mk_fun "core::iter::range::{core::iter::range::Step<u8>}::steps_between"
      "core.iter.range.StepU8.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 399 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<usize>}::backward_checked"
      "core.iter.range.StepUsize.backward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 403 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<usize>}::backward_overflowing"
      "core.iter.range.StepUsize.backward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 397 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<usize>}::forward_checked"
      "core.iter.range.StepUsize.forward_checked";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 401 *)
    mk_fun
      "core::iter::range::{core::iter::range::Step<usize>}::forward_overflowing"
      "core.iter.range.StepUsize.forward_overflowing";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 395 *)
    mk_fun "core::iter::range::{core::iter::range::Step<usize>}::steps_between"
      "core.iter.range.StepUsize.steps_between";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 1027 *)
    mk_fun
      "core::iter::range::{core::iter::traits::double_ended::DoubleEndedIterator<core::ops::range::Range<@A>, \
       @A>}::next_back"
      "core.ops.range.Range.Insts.CoreIterTraitsDoubleEndedIterator.next_back";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 1061 *)
    mk_fun
      "core::iter::range::{core::iter::traits::double_ended::DoubleEndedIterator<core::ops::range::RangeInclusive<@A>, \
       @A>}::next_back"
      "core.ops.range.RangeInclusive.Insts.CoreIterTraitsDoubleEndedIterator.next_back";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 660 *)
    mk_fun
      "core::iter::range::{core::iter::traits::iterator::Iterator<core::ops::range::Range<@A>, \
       @A>}::next"
      "core.iter.range.IteratorRange.next";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 675 *)
    mk_fun
      "core::iter::range::{core::iter::traits::iterator::Iterator<core::ops::range::Range<@A>, \
       @A>}::size_hint"
      "core.iter.range.IteratorRange.size_hint";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 765 *)
    mk_fun
      "core::iter::range::{core::iter::traits::iterator::Iterator<core::ops::range::RangeInclusive<@A>, \
       @A>}::next"
      "core.ops.range.RangeInclusive.Insts.CoreIterTraitsIteratorIterator.next";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 13 *)
    mk_fun "core::iter::sources::empty::empty" "core.iter.sources.empty.empty";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 36 *)
    mk_fun
      "core::iter::sources::empty::{core::clone::Clone<core::iter::sources::empty::Empty<@T>>}::clone"
      "core.iter.sources.empty.Empty.clone";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 17 *)
    mk_fun
      "core::iter::sources::empty::{core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, \
       @T>}::next"
      "core.iter.sources.empty.Empty.next";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 23 *)
    mk_fun
      "core::iter::sources::empty::{core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, \
       @T>}::size_hint"
      "core.iter.sources.empty.Empty.size_hint";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 333 *)
    mk_fun "core::iter::sources::once::once" "core.iter.sources.once.make";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 338 *)
    mk_fun
      "core::iter::sources::once::{core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, \
       @T>}::next"
      "core.iter.sources.once.Once.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 344 *)
    mk_fun
      "core::iter::sources::once::{core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, \
       @T>}::size_hint"
      "core.iter.sources.once.Once.size_hint";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 85 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i128, &'a \
       i128>}::sum"
      "core.iter.traits.accum.checked.SumSharedI128.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 85 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i128, \
       i128>}::sum"
      "core.iter.traits.accum.checked.SumI128.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 82 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i16, &'a \
       i16>}::sum"
      "core.iter.traits.accum.checked.SumSharedI16.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 82 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i16, \
       i16>}::sum"
      "core.iter.traits.accum.checked.SumI16.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 83 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i32, &'a \
       i32>}::sum"
      "core.iter.traits.accum.checked.SumSharedI32.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 83 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i32, \
       i32>}::sum"
      "core.iter.traits.accum.checked.SumI32.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 84 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i64, &'a \
       i64>}::sum"
      "core.iter.traits.accum.checked.SumSharedI64.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 84 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i64, \
       i64>}::sum"
      "core.iter.traits.accum.checked.SumI64.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 81 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i8, &'a \
       i8>}::sum"
      "core.iter.traits.accum.checked.SumSharedI8.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 81 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<i8, i8>}::sum"
      "core.iter.traits.accum.checked.SumI8.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 86 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<isize, &'a \
       isize>}::sum"
      "core.iter.traits.accum.checked.SumSharedIsize.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 86 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<isize, \
       isize>}::sum"
      "core.iter.traits.accum.checked.SumIsize.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 79 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u128, &'a \
       u128>}::sum"
      "core.iter.traits.accum.checked.SumSharedU128.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 79 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u128, \
       u128>}::sum"
      "core.iter.traits.accum.checked.SumU128.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 76 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u16, &'a \
       u16>}::sum"
      "core.iter.traits.accum.checked.SumSharedU16.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 76 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u16, \
       u16>}::sum"
      "core.iter.traits.accum.checked.SumU16.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 77 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u32, &'a \
       u32>}::sum"
      "core.iter.traits.accum.checked.SumSharedU32.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 77 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u32, \
       u32>}::sum"
      "core.iter.traits.accum.checked.SumU32.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 78 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u64, &'a \
       u64>}::sum"
      "core.iter.traits.accum.checked.SumSharedU64.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 78 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u64, \
       u64>}::sum"
      "core.iter.traits.accum.checked.SumU64.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 75 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u8, &'a \
       u8>}::sum"
      "core.iter.traits.accum.checked.SumSharedU8.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 75 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<u8, u8>}::sum"
      "core.iter.traits.accum.checked.SumU8.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 80 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<usize, &'a \
       usize>}::sum"
      "core.iter.traits.accum.checked.SumSharedUsize.sum";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 80 *)
    mk_fun
      "core::iter::traits::accum::{core::iter::traits::accum::Sum<usize, \
       usize>}::sum"
      "core.iter.traits.accum.checked.SumUsize.sum";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 204 *)
    mk_fun
      "core::iter::traits::collect::{core::iter::traits::collect::IntoIterator<@I, \
       @Item, @I>}::into_iter"
      "core.iter.traits.collect.IntoIterator.Blanket.into_iter";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 832 *)
    mk_fun "core::iter::traits::double_ended::DoubleEndedIterator::rfind"
      "core.iter.traits.double_ended.DoubleEndedIterator.rfind.default";
    (* file: "Aeneas/Std/IteratorQuantifiers.lean", line: 20 *)
    mk_fun "core::iter::traits::iterator::Iterator::all"
      "core.iter.traits.iterator.Iterator.all.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 292 *)
    mk_fun "core::iter::traits::iterator::Iterator::any"
      "core.iter.traits.iterator.Iterator.any.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 367 *)
    mk_fun "core::iter::traits::iterator::Iterator::chain"
      "core.iter.traits.iterator.Iterator.chain.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 221 *)
    mk_fun "core::iter::traits::iterator::Iterator::collect"
      "core.iter.traits.iterator.Iterator.collect.default";
    (* file: "Aeneas/Std/IteratorCopied.lean", line: 14 *)
    mk_fun "core::iter::traits::iterator::Iterator::copied"
      "core.iter.traits.iterator.Iterator.copied.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 126 *)
    mk_fun "core::iter::traits::iterator::Iterator::enumerate"
      "core.iter.traits.iterator.Iterator.enumerate.trait_default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 428 *)
    mk_fun "core::iter::traits::iterator::Iterator::filter"
      "core.iter.traits.iterator.Iterator.filter.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 157 *)
    mk_fun "core::iter::traits::iterator::Iterator::filter_map"
      "core.iter.traits.iterator.Iterator.filter_map.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 40 *)
    mk_fun "core::iter::traits::iterator::Iterator::find"
      "core.iter.traits.iterator.Iterator.find.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 307 *)
    mk_fun "core::iter::traits::iterator::Iterator::find_map"
      "core.iter.traits.iterator.Iterator.find_map.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 745 *)
    mk_fun "core::iter::traits::iterator::Iterator::flat_map"
      "core.iter.traits.iterator.Iterator.flat_map.default";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 45 *)
    mk_fun "core::iter::traits::iterator::Iterator::flatten"
      "core.iter.traits.iterator.Iterator.flatten.default";
    (* file: "Aeneas/Std/IteratorFold.lean", line: 10 *)
    mk_fun "core::iter::traits::iterator::Iterator::fold"
      "core.iter.traits.iterator.Iterator.fold.default";
    (* file: "Aeneas/Std/IteratorLast.lean", line: 14 *)
    mk_fun "core::iter::traits::iterator::Iterator::last"
      "core.iter.traits.iterator.Iterator.last.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 208 *)
    mk_fun "core::iter::traits::iterator::Iterator::map"
      "core.iter.traits.iterator.Iterator.map.default";
    (* file: "Aeneas/Std/IteratorMinByKey.lean", line: 10 *)
    mk_fun "core::iter::traits::iterator::Iterator::min_by_key"
      "core.iter.traits.iterator.Iterator.min_by_key.default";
    (* file: "Aeneas/Std/IteratorPartition.lean", line: 139 *)
    mk_fun "core::iter::traits::iterator::Iterator::partition"
      "core.iter.traits.iterator.Iterator.partition.default";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 17 *)
    mk_fun "core::iter::traits::iterator::Iterator::peekable"
      "core.iter.traits.iterator.Iterator.peekable.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 78 *)
    mk_fun "core::iter::traits::iterator::Iterator::position"
      "core.iter.traits.iterator.Iterator.position.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 811 *)
    mk_fun "core::iter::traits::iterator::Iterator::rev"
      "core.iter.traits.iterator.Iterator.rev.trait_default";
    (* file: "Aeneas/Std/ReversePosition.lean", line: 25 *)
    mk_fun "core::iter::traits::iterator::Iterator::rposition"
      "core.iter.traits.iterator.Iterator.rposition.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 112 *)
    mk_fun "core::iter::traits::iterator::Iterator::size_hint"
      "core.iter.traits.iterator.Iterator.size_hint.trait_default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 118 *)
    mk_fun "core::iter::traits::iterator::Iterator::step_by"
      "core.iter.traits.iterator.Iterator.step_by.trait_default";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 11 *)
    mk_fun "core::iter::traits::iterator::Iterator::sum"
      "core.iter.traits.iterator.Iterator.sum.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 134 *)
    mk_fun "core::iter::traits::iterator::Iterator::take"
      "core.iter.traits.iterator.Iterator.take.trait_default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 825 *)
    mk_fun "core::iter::traits::iterator::Iterator::take_while"
      "core.iter.traits.iterator.Iterator.take_while.trait_default";
    (* file: "Aeneas/Std/IteratorTryFold.lean", line: 11 *)
    mk_fun "core::iter::traits::iterator::Iterator::try_fold"
      "core.iter.traits.iterator.Iterator.try_fold.default";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 797 *)
    mk_fun "core::iter::traits::iterator::Iterator::zip"
      "core.iter.traits.iterator.Iterator.zip.trait_default";
    (* file: "Aeneas/Std/Core/Core.lean", line: 56 *)
    mk_fun "core::mem::replace" "core.mem.replace" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Core/Core.lean", line: 60 *)
    mk_fun "core::mem::swap" "core.mem.swap" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 72 *)
    mk_fun "core::mem::take_borrowed" "core.mem.take_borrowed";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 654 *)
    mk_fun
      "core::num::error::{core::fmt::Debug<core::num::error::TryFromIntError>}::fmt"
      "core.num.error.DebugTryFromIntError.fmt";
    (* file: "Aeneas/Std/ParseInt.lean", line: 17 *)
    mk_fun "core::num::error::{core::num::error::ParseIntError}::kind"
      "core.num.error.ParseIntError.getKind";
    (* file: "Aeneas/Std/Scalar/NonZero.lean", line: 44 *)
    mk_fun "core::num::nonzero::{core::num::nonzero::NonZero<@T, @I>}::get"
      "core.num.nonzero.NonZero.get";
    (* file: "Aeneas/Std/Scalar/NonZero.lean", line: 38 *)
    mk_fun "core::num::nonzero::{core::num::nonzero::NonZero<@T, @I>}::new"
      "core.num.nonzero.NonZero.new";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 76 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<u128, \
       core::num::niche_types::NonZeroU128Inner>}::is_power_of_two"
      "core.num.nonzero.NonZeroU128.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 40 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<u16, \
       core::num::niche_types::NonZeroU16Inner>}::is_power_of_two"
      "core.num.nonzero.NonZeroU16.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 52 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<u32, \
       core::num::niche_types::NonZeroU32Inner>}::is_power_of_two"
      "core.num.nonzero.NonZeroU32.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 64 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<u64, \
       core::num::niche_types::NonZeroU64Inner>}::is_power_of_two"
      "core.num.nonzero.NonZeroU64.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 28 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<u8, \
       core::num::niche_types::NonZeroU8Inner>}::is_power_of_two"
      "core.num.nonzero.NonZeroU8.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 88 *)
    mk_fun
      "core::num::nonzero::{core::num::nonzero::NonZero<usize, \
       core::num::niche_types::NonZeroUsizeInner>}::is_power_of_two"
      "core.num.nonzero.NonZeroUsize.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 82 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<u128, \
       core::num::nonzero::NonZero<u128, \
       core::num::niche_types::NonZeroU128Inner>, u128>}::rem"
      "core.num.nonzero.RemU128NonZeroU128.rem";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 46 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<u16, \
       core::num::nonzero::NonZero<u16, \
       core::num::niche_types::NonZeroU16Inner>, u16>}::rem"
      "core.num.nonzero.RemU16NonZeroU16.rem";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 58 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<u32, \
       core::num::nonzero::NonZero<u32, \
       core::num::niche_types::NonZeroU32Inner>, u32>}::rem"
      "core.num.nonzero.RemU32NonZeroU32.rem";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 70 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<u64, \
       core::num::nonzero::NonZero<u64, \
       core::num::niche_types::NonZeroU64Inner>, u64>}::rem"
      "core.num.nonzero.RemU64NonZeroU64.rem";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 34 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<u8, \
       core::num::nonzero::NonZero<u8, \
       core::num::niche_types::NonZeroU8Inner>, u8>}::rem"
      "core.num.nonzero.RemU8NonZeroU8.rem";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 94 *)
    mk_fun
      "core::num::nonzero::{core::ops::arith::Rem<usize, \
       core::num::nonzero::NonZero<usize, \
       core::num::niche_types::NonZeroUsizeInner>, usize>}::rem"
      "core.num.nonzero.RemUsizeNonZeroUsize.rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 43 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::add"
      "core.num.wrapping.WrappingU128.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 31 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::add"
      "core.num.wrapping.WrappingU16.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 35 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::add"
      "core.num.wrapping.WrappingU32.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 39 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::add"
      "core.num.wrapping.WrappingU64.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 27 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::add"
      "core.num.wrapping.WrappingU8.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 47 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Add<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::add"
      "core.num.wrapping.WrappingUsize.add";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 109 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::mul"
      "core.num.wrapping.WrappingU128.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 97 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::mul"
      "core.num.wrapping.WrappingU16.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 101 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::mul"
      "core.num.wrapping.WrappingU32.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 105 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::mul"
      "core.num.wrapping.WrappingU64.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 93 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::mul"
      "core.num.wrapping.WrappingU8.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 113 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Mul<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::mul"
      "core.num.wrapping.WrappingUsize.mul";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 76 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::sub"
      "core.num.wrapping.WrappingU128.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 64 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::sub"
      "core.num.wrapping.WrappingU16.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 68 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::sub"
      "core.num.wrapping.WrappingU32.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 72 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::sub"
      "core.num.wrapping.WrappingU64.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 60 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::sub"
      "core.num.wrapping.WrappingU8.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 80 *)
    mk_fun
      "core::num::wrapping::{core::ops::arith::Sub<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::sub"
      "core.num.wrapping.WrappingUsize.sub";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 142 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::bitand"
      "core.num.wrapping.WrappingU128.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 130 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::bitand"
      "core.num.wrapping.WrappingU16.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 134 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::bitand"
      "core.num.wrapping.WrappingU32.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 138 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::bitand"
      "core.num.wrapping.WrappingU64.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 126 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::bitand"
      "core.num.wrapping.WrappingU8.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 146 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitAnd<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::bitand"
      "core.num.wrapping.WrappingUsize.bitand";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 175 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::bitor"
      "core.num.wrapping.WrappingU128.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 163 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::bitor"
      "core.num.wrapping.WrappingU16.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 167 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::bitor"
      "core.num.wrapping.WrappingU32.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 171 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::bitor"
      "core.num.wrapping.WrappingU64.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 159 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::bitor"
      "core.num.wrapping.WrappingU8.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 179 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitOr<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::bitor"
      "core.num.wrapping.WrappingUsize.bitor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 208 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>, \
       core::num::wrapping::Wrapping<u128>>}::bitxor"
      "core.num.wrapping.WrappingU128.bitxor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 196 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>, \
       core::num::wrapping::Wrapping<u16>>}::bitxor"
      "core.num.wrapping.WrappingU16.bitxor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 200 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>, \
       core::num::wrapping::Wrapping<u32>>}::bitxor"
      "core.num.wrapping.WrappingU32.bitxor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 204 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>, \
       core::num::wrapping::Wrapping<u64>>}::bitxor"
      "core.num.wrapping.WrappingU64.bitxor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 192 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>, \
       core::num::wrapping::Wrapping<u8>>}::bitxor"
      "core.num.wrapping.WrappingU8.bitxor";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Wrapping.lean", line: 212 *)
    mk_fun
      "core::num::wrapping::{core::ops::bit::BitXor<core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>, \
       core::num::wrapping::Wrapping<usize>>}::bitxor"
      "core.num.wrapping.WrappingUsize.bitxor";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 103 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<i128, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrI128.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 82 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<i16, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrI16.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 89 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<i32, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrI32.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 96 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<i64, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrI64.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 75 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<i8, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrI8.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 110 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<isize, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrIsize.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 145 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<u128, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrU128.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 124 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<u16, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrU16.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 131 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<u32, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrU32.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 138 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<u64, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrU64.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 117 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<u8, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrU8.from_str";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 152 *)
    mk_fun
      "core::num::{core::str::traits::FromStr<usize, \
       core::num::error::ParseIntError>}::from_str"
      "core.num.FromStrUsize.from_str";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 706 *)
    mk_fun "core::num::{i128}::cast_unsigned" "core.num.I128.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 83 *)
    mk_fun "core::num::{i128}::checked_shl" "I128.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 64 *)
    mk_fun "core::num::{i128}::saturating_mul" "I128.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 71 *)
    mk_fun "core::num::{i128}::unsigned_abs" "core.num.I128.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 52 *)
    mk_fun "core::num::{i128}::wrapping_div" "core.num.I128.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 89 *)
    mk_fun "core::num::{i128}::wrapping_rem" "core.num.I128.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 46 *)
    mk_fun "core::num::{i128}::wrapping_shl" "core.num.I128.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 47 *)
    mk_fun "core::num::{i128}::wrapping_shr" "core.num.I128.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 688 *)
    mk_fun "core::num::{i16}::cast_unsigned" "core.num.I16.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 71 *)
    mk_fun "core::num::{i16}::checked_shl" "I16.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 55 *)
    mk_fun "core::num::{i16}::saturating_mul" "I16.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 44 *)
    mk_fun "core::num::{i16}::unsigned_abs" "core.num.I16.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 49 *)
    mk_fun "core::num::{i16}::wrapping_div" "core.num.I16.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 86 *)
    mk_fun "core::num::{i16}::wrapping_rem" "core.num.I16.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 43 *)
    mk_fun "core::num::{i16}::wrapping_shl" "core.num.I16.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 44 *)
    mk_fun "core::num::{i16}::wrapping_shr" "core.num.I16.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 694 *)
    mk_fun "core::num::{i32}::cast_unsigned" "core.num.I32.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 75 *)
    mk_fun "core::num::{i32}::checked_shl" "I32.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 58 *)
    mk_fun "core::num::{i32}::saturating_mul" "I32.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 53 *)
    mk_fun "core::num::{i32}::unsigned_abs" "core.num.I32.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 50 *)
    mk_fun "core::num::{i32}::wrapping_div" "core.num.I32.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 87 *)
    mk_fun "core::num::{i32}::wrapping_rem" "core.num.I32.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 44 *)
    mk_fun "core::num::{i32}::wrapping_shl" "core.num.I32.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 45 *)
    mk_fun "core::num::{i32}::wrapping_shr" "core.num.I32.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 700 *)
    mk_fun "core::num::{i64}::cast_unsigned" "core.num.I64.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 79 *)
    mk_fun "core::num::{i64}::checked_shl" "I64.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 61 *)
    mk_fun "core::num::{i64}::saturating_mul" "I64.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 62 *)
    mk_fun "core::num::{i64}::unsigned_abs" "core.num.I64.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 51 *)
    mk_fun "core::num::{i64}::wrapping_div" "core.num.I64.wrapping_div";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 19 *)
    mk_fun "core::num::{i64}::wrapping_neg" "core.num.I64.wrapping_neg";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 88 *)
    mk_fun "core::num::{i64}::wrapping_rem" "core.num.I64.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 45 *)
    mk_fun "core::num::{i64}::wrapping_shl" "core.num.I64.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 46 *)
    mk_fun "core::num::{i64}::wrapping_shr" "core.num.I64.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 682 *)
    mk_fun "core::num::{i8}::cast_unsigned" "core.num.I8.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 67 *)
    mk_fun "core::num::{i8}::checked_shl" "I8.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 52 *)
    mk_fun "core::num::{i8}::saturating_mul" "I8.saturating_mul" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 35 *)
    mk_fun "core::num::{i8}::unsigned_abs" "core.num.I8.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 48 *)
    mk_fun "core::num::{i8}::wrapping_div" "core.num.I8.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 85 *)
    mk_fun "core::num::{i8}::wrapping_rem" "core.num.I8.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 42 *)
    mk_fun "core::num::{i8}::wrapping_shl" "core.num.I8.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 43 *)
    mk_fun "core::num::{i8}::wrapping_shr" "core.num.I8.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 712 *)
    mk_fun "core::num::{isize}::cast_unsigned" "core.num.Isize.cast_unsigned";
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 87 *)
    mk_fun "core::num::{isize}::checked_shl" "Isize.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 67 *)
    mk_fun "core::num::{isize}::saturating_mul" "Isize.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/UnsignedAbs.lean", line: 80 *)
    mk_fun "core::num::{isize}::unsigned_abs" "core.num.Isize.unsigned_abs";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 53 *)
    mk_fun "core::num::{isize}::wrapping_div" "core.num.Isize.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 90 *)
    mk_fun "core::num::{isize}::wrapping_rem" "core.num.Isize.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 47 *)
    mk_fun "core::num::{isize}::wrapping_shl" "core.num.Isize.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 48 *)
    mk_fun "core::num::{isize}::wrapping_shr" "core.num.Isize.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 703 *)
    mk_fun "core::num::{u128}::cast_signed" "core.num.U128.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 49 *)
    mk_fun "core::num::{u128}::checked_add_signed" "U128.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 68 *)
    mk_fun "core::num::{u128}::checked_next_multiple_of"
      "U128.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 107 *)
    mk_fun "core::num::{u128}::checked_next_power_of_two"
      "core.num.U128.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 59 *)
    mk_fun "core::num::{u128}::checked_shl" "U128.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 37 *)
    mk_fun "core::num::{u128}::div_ceil" "core.num.U128.div_ceil";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 148 *)
    mk_fun "core::num::{u128}::ilog2" "core.num.U128.ilog2";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 796 *)
    mk_fun "core::num::{u128}::is_multiple_of" "core.num.U128.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 29 *)
    mk_fun "core::num::{u128}::is_power_of_two" "core.num.U128.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 98 *)
    mk_fun "core::num::{u128}::next_multiple_of"
      "core.num.U128.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 83 *)
    mk_fun "core::num::{u128}::next_power_of_two"
      "core.num.U128.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 46 *)
    mk_fun "core::num::{u128}::saturating_mul" "U128.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 46 *)
    mk_fun "core::num::{u128}::wrapping_add_signed" "U128.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 46 *)
    mk_fun "core::num::{u128}::wrapping_div" "core.num.U128.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 83 *)
    mk_fun "core::num::{u128}::wrapping_rem" "core.num.U128.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 40 *)
    mk_fun "core::num::{u128}::wrapping_shl" "core.num.U128.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 41 *)
    mk_fun "core::num::{u128}::wrapping_shr" "core.num.U128.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 685 *)
    mk_fun "core::num::{u16}::cast_signed" "core.num.U16.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 37 *)
    mk_fun "core::num::{u16}::checked_add_signed" "U16.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 56 *)
    mk_fun "core::num::{u16}::checked_next_multiple_of"
      "U16.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 95 *)
    mk_fun "core::num::{u16}::checked_next_power_of_two"
      "core.num.U16.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 47 *)
    mk_fun "core::num::{u16}::checked_shl" "U16.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 28 *)
    mk_fun "core::num::{u16}::div_ceil" "core.num.U16.div_ceil";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 139 *)
    mk_fun "core::num::{u16}::ilog2" "core.num.U16.ilog2";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 787 *)
    mk_fun "core::num::{u16}::is_multiple_of" "core.num.U16.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 20 *)
    mk_fun "core::num::{u16}::is_power_of_two" "core.num.U16.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 89 *)
    mk_fun "core::num::{u16}::next_multiple_of" "core.num.U16.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 71 *)
    mk_fun "core::num::{u16}::next_power_of_two"
      "core.num.U16.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 37 *)
    mk_fun "core::num::{u16}::saturating_mul" "U16.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 34 *)
    mk_fun "core::num::{u16}::wrapping_add_signed" "U16.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 43 *)
    mk_fun "core::num::{u16}::wrapping_div" "core.num.U16.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 80 *)
    mk_fun "core::num::{u16}::wrapping_rem" "core.num.U16.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 37 *)
    mk_fun "core::num::{u16}::wrapping_shl" "core.num.U16.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 38 *)
    mk_fun "core::num::{u16}::wrapping_shr" "core.num.U16.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 691 *)
    mk_fun "core::num::{u32}::cast_signed" "core.num.U32.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 41 *)
    mk_fun "core::num::{u32}::checked_add_signed" "U32.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 60 *)
    mk_fun "core::num::{u32}::checked_next_multiple_of"
      "U32.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 99 *)
    mk_fun "core::num::{u32}::checked_next_power_of_two"
      "core.num.U32.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 51 *)
    mk_fun "core::num::{u32}::checked_shl" "U32.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 31 *)
    mk_fun "core::num::{u32}::div_ceil" "core.num.U32.div_ceil";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 142 *)
    mk_fun "core::num::{u32}::ilog2" "core.num.U32.ilog2";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 790 *)
    mk_fun "core::num::{u32}::is_multiple_of" "core.num.U32.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 23 *)
    mk_fun "core::num::{u32}::is_power_of_two" "core.num.U32.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 92 *)
    mk_fun "core::num::{u32}::next_multiple_of" "core.num.U32.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 75 *)
    mk_fun "core::num::{u32}::next_power_of_two"
      "core.num.U32.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 40 *)
    mk_fun "core::num::{u32}::saturating_mul" "U32.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 38 *)
    mk_fun "core::num::{u32}::wrapping_add_signed" "U32.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 44 *)
    mk_fun "core::num::{u32}::wrapping_div" "core.num.U32.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 81 *)
    mk_fun "core::num::{u32}::wrapping_rem" "core.num.U32.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 38 *)
    mk_fun "core::num::{u32}::wrapping_shl" "core.num.U32.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 39 *)
    mk_fun "core::num::{u32}::wrapping_shr" "core.num.U32.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 697 *)
    mk_fun "core::num::{u64}::cast_signed" "core.num.U64.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 45 *)
    mk_fun "core::num::{u64}::checked_add_signed" "U64.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 64 *)
    mk_fun "core::num::{u64}::checked_next_multiple_of"
      "U64.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 103 *)
    mk_fun "core::num::{u64}::checked_next_power_of_two"
      "core.num.U64.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 55 *)
    mk_fun "core::num::{u64}::checked_shl" "U64.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 34 *)
    mk_fun "core::num::{u64}::div_ceil" "core.num.U64.div_ceil";
    (* file: "Aeneas/Std/ParseInt.lean", line: 93 *)
    mk_fun "core::num::{u64}::from_str_radix" "core.num.U64.from_str_radix";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 145 *)
    mk_fun "core::num::{u64}::ilog2" "core.num.U64.ilog2";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 793 *)
    mk_fun "core::num::{u64}::is_multiple_of" "core.num.U64.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 26 *)
    mk_fun "core::num::{u64}::is_power_of_two" "core.num.U64.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 95 *)
    mk_fun "core::num::{u64}::next_multiple_of" "core.num.U64.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 79 *)
    mk_fun "core::num::{u64}::next_power_of_two"
      "core.num.U64.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 43 *)
    mk_fun "core::num::{u64}::saturating_mul" "U64.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 42 *)
    mk_fun "core::num::{u64}::wrapping_add_signed" "U64.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 45 *)
    mk_fun "core::num::{u64}::wrapping_div" "core.num.U64.wrapping_div";
    (* file: "Aeneas/Std/Scalar/NonZeroOps.lean", line: 15 *)
    mk_fun "core::num::{u64}::wrapping_neg" "core.num.U64.wrapping_neg";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 82 *)
    mk_fun "core::num::{u64}::wrapping_rem" "core.num.U64.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 39 *)
    mk_fun "core::num::{u64}::wrapping_shl" "core.num.U64.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 40 *)
    mk_fun "core::num::{u64}::wrapping_shr" "core.num.U64.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 679 *)
    mk_fun "core::num::{u8}::cast_signed" "core.num.U8.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 33 *)
    mk_fun "core::num::{u8}::checked_add_signed" "U8.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 52 *)
    mk_fun "core::num::{u8}::checked_next_multiple_of"
      "U8.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 91 *)
    mk_fun "core::num::{u8}::checked_next_power_of_two"
      "core.num.U8.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 43 *)
    mk_fun "core::num::{u8}::checked_shl" "U8.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 25 *)
    mk_fun "core::num::{u8}::div_ceil" "core.num.U8.div_ceil";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 136 *)
    mk_fun "core::num::{u8}::ilog2" "core.num.U8.ilog2";
    (* file: "Aeneas/Std/StringIter.lean", line: 72 *)
    mk_fun "core::num::{u8}::is_ascii" "core.num.U8.is_ascii";
    (* file: "Aeneas/Std/StringIter.lean", line: 76 *)
    mk_fun "core::num::{u8}::is_ascii_digit" "core.num.U8.is_ascii_digit";
    (* file: "Aeneas/Std/StringIter.lean", line: 80 *)
    mk_fun "core::num::{u8}::is_ascii_hexdigit" "core.num.U8.is_ascii_hexdigit";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 784 *)
    mk_fun "core::num::{u8}::is_multiple_of" "core.num.U8.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 17 *)
    mk_fun "core::num::{u8}::is_power_of_two" "core.num.U8.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 86 *)
    mk_fun "core::num::{u8}::next_multiple_of" "core.num.U8.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 67 *)
    mk_fun "core::num::{u8}::next_power_of_two" "core.num.U8.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 34 *)
    mk_fun "core::num::{u8}::saturating_mul" "U8.saturating_mul" ~can_fail:false;
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 13 *)
    mk_fun "core::num::{u8}::to_ascii_lowercase"
      "core.num.U8.to_ascii_lowercase";
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 30 *)
    mk_fun "core::num::{u8}::wrapping_add_signed" "U8.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 42 *)
    mk_fun "core::num::{u8}::wrapping_div" "core.num.U8.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 79 *)
    mk_fun "core::num::{u8}::wrapping_rem" "core.num.U8.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 36 *)
    mk_fun "core::num::{u8}::wrapping_shl" "core.num.U8.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 37 *)
    mk_fun "core::num::{u8}::wrapping_shr" "core.num.U8.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 709 *)
    mk_fun "core::num::{usize}::cast_signed" "core.num.Usize.cast_signed";
    (* file: "Aeneas/Std/Scalar/CheckedOps/SignedAdd.lean", line: 53 *)
    mk_fun "core::num::{usize}::checked_add_signed" "Usize.checked_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 72 *)
    mk_fun "core::num::{usize}::checked_next_multiple_of"
      "Usize.checked_next_multiple_of" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 111 *)
    mk_fun "core::num::{usize}::checked_next_power_of_two"
      "core.num.Usize.checked_next_power_of_two" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/CheckedOps/CheckedShift.lean", line: 63 *)
    mk_fun "core::num::{usize}::checked_shl" "Usize.checked_shl" ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/DivCeil.lean", line: 40 *)
    mk_fun "core::num::{usize}::div_ceil" "core.num.Usize.div_ceil";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 151 *)
    mk_fun "core::num::{usize}::ilog2" "core.num.Usize.ilog2";
    (* file: "Aeneas/Std/Scalar/CoreConvertNum.lean", line: 799 *)
    mk_fun "core::num::{usize}::is_multiple_of" "core.num.Usize.is_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 32 *)
    mk_fun "core::num::{usize}::is_power_of_two"
      "core.num.Usize.is_power_of_two";
    (* file: "Aeneas/Std/Scalar/CheckedOps/NextMultiple.lean", line: 101 *)
    mk_fun "core::num::{usize}::next_multiple_of"
      "core.num.Usize.next_multiple_of";
    (* file: "Aeneas/Std/Scalar/Pow.lean", line: 87 *)
    mk_fun "core::num::{usize}::next_power_of_two"
      "core.num.Usize.next_power_of_two";
    (* file: "Aeneas/Std/Scalar/SaturatingMul.lean", line: 49 *)
    mk_fun "core::num::{usize}::saturating_mul" "Usize.saturating_mul"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/SignedAdd.lean", line: 50 *)
    mk_fun "core::num::{usize}::wrapping_add_signed" "Usize.wrapping_add_signed"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 47 *)
    mk_fun "core::num::{usize}::wrapping_div" "core.num.Usize.wrapping_div";
    (* file: "Aeneas/Std/Scalar/WrappingOps/DivRem.lean", line: 84 *)
    mk_fun "core::num::{usize}::wrapping_rem" "core.num.Usize.wrapping_rem";
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shl.lean", line: 41 *)
    mk_fun "core::num::{usize}::wrapping_shl" "core.num.Usize.wrapping_shl"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/WrappingOps/Shr.lean", line: 42 *)
    mk_fun "core::num::{usize}::wrapping_shr" "core.num.Usize.wrapping_shr"
      ~can_fail:false;
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 176 *)
    mk_fun
      "core::ops::arith::{core::ops::arith::Add<&'0 u128, u128, u128>}::add"
      "SharedU128.Insts.CoreOpsArithAddU128U128.add";
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 170 *)
    mk_fun "core::ops::arith::{core::ops::arith::Add<&'0 u16, u16, u16>}::add"
      "SharedU16.Insts.CoreOpsArithAddU16U16.add";
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 172 *)
    mk_fun "core::ops::arith::{core::ops::arith::Add<&'0 u32, u32, u32>}::add"
      "SharedU32.Insts.CoreOpsArithAddU32U32.add";
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 174 *)
    mk_fun "core::ops::arith::{core::ops::arith::Add<&'0 u64, u64, u64>}::add"
      "SharedU64.Insts.CoreOpsArithAddU64U64.add";
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 168 *)
    mk_fun "core::ops::arith::{core::ops::arith::Add<&'0 u8, u8, u8>}::add"
      "SharedU8.Insts.CoreOpsArithAddU8U8.add";
    (* file: "Aeneas/Std/Scalar/Ops/Add.lean", line: 178 *)
    mk_fun
      "core::ops::arith::{core::ops::arith::Add<&'0 usize, usize, usize>}::add"
      "SharedUsize.Insts.CoreOpsArithAddUsizeUsize.add";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 259 *)
    mk_fun "core::ops::bit::{core::ops::bit::BitAnd<&'0 u32, u32, u32>}::bitand"
      "core.ops.bit.BitAndSharedU32.bitand";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 246 *)
    mk_fun "core::ops::bit::{core::ops::bit::BitAnd<&'0 u8, u8, u8>}::bitand"
      "core.ops.bit.BitAndSharedU8.bitand";
    (* file: "Aeneas/Std/Core/Ops.lean", line: 39 *)
    mk_fun "core::ops::drop::Drop::drop" "core.ops.drop.Drop.drop.default";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 122 *)
    mk_fun
      "core::ops::function::impls::{core::ops::function::Fn<&'a @F, @A, \
       @O>}::call"
      "core.ops.function.FnShared.call";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 109 *)
    mk_fun
      "core::ops::function::impls::{core::ops::function::FnMut<&'a @F, @A, \
       @O>}::call_mut"
      "core.ops.function.FnMutShared.call_mut";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 98 *)
    mk_fun
      "core::ops::function::impls::{core::ops::function::FnOnce<&'a @F, @A, \
       @O>}::call_once"
      "core.ops.function.FnOnceShared.call_once";
    (* file: "Aeneas/Std/RangeClone.lean", line: 11 *)
    mk_fun
      "core::ops::range::{core::clone::Clone<core::ops::range::Range<@Idx>>}::clone"
      "core.ops.range.CloneRange.clone";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 633 *)
    mk_fun "core::ops::range::{core::ops::range::Range<@Idx>}::contains"
      "core.ops.range.Range.contains";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 626 *)
    mk_fun "core::ops::range::{core::ops::range::Range<@Idx>}::is_empty"
      "core.ops.range.Range.is_empty";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 121 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, \
       core::ops::range::Bound<@T>), @T>}::end_bound"
      "core.ops.range.BoundsPair.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 116 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, \
       core::ops::range::Bound<@T>), @T>}::start_bound"
      "core.ops.range.BoundsPair.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 74 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::Range<@T>, \
       @T>}::end_bound"
      "core.ops.range.BoundsRange.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 69 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::Range<@T>, \
       @T>}::start_bound"
      "core.ops.range.BoundsRange.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 29 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, \
       @T>}::end_bound"
      "core.ops.range.BoundsRangeFrom.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 24 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, \
       @T>}::start_bound"
      "core.ops.range.BoundsRangeFrom.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 106 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFull, \
       @T>}::end_bound"
      "core.ops.range.BoundsRangeFull.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 101 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeFull, \
       @T>}::start_bound"
      "core.ops.range.BoundsRangeFull.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 91 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, \
       @T>}::end_bound"
      "core.ops.range.BoundsRangeInclusive.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 84 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, \
       @T>}::start_bound"
      "core.ops.range.BoundsRangeInclusive.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 44 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, \
       @T>}::end_bound"
      "core.ops.range.BoundsRangeTo.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 39 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, \
       @T>}::start_bound"
      "core.ops.range.BoundsRangeTo.start_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 59 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, \
       @T>}::end_bound"
      "core.ops.range.BoundsRangeToInclusive.end_bound";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 54 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, \
       @T>}::start_bound"
      "core.ops.range.BoundsRangeToInclusive.start_bound";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 643 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeInclusive<@Idx>}::contains"
      "core.ops.range.RangeInclusive.contains";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 740 *)
    mk_fun
      "core::ops::range::{core::ops::range::RangeInclusive<@Idx>}::is_empty"
      "core.ops.range.RangeInclusive.is_empty";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 735 *)
    mk_fun "core::ops::range::{core::ops::range::RangeInclusive<@Idx>}::new"
      "core.ops.range.RangeInclusive.new";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 162 *)
    mk_fun "core::option::Option::Some" "core.option.Option.Some.constructor";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 166 *)
    mk_fun
      "core::option::Option::{core::ops::function::FnOnce<@,\
      \ (@T), core::option::Option<@T>>}::call_once"
      "core.option.Option.Some.constructor.call_once";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 30 *)
    mk_fun "core::option::{core::clone::Clone<core::option::Option<@T>>}::clone"
      "core.option.CloneOption.clone";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 39 *)
    mk_fun
      "core::option::{core::clone::Clone<core::option::Option<@T>>}::clone_from"
      "core.option.CloneOption.clone_from";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 39 *)
    mk_fun
      "core::option::{core::cmp::PartialEq<core::option::Option<@T>, \
       core::option::Option<@T>>}::eq"
      "core.option.PartialEqOption.eq";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 205 *)
    mk_fun
      "core::option::{core::cmp::PartialOrd<core::option::Option<@T>, \
       core::option::Option<@T>>}::partial_cmp"
      "core.option.PartialOrdOption.partial_cmp";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 35 *)
    mk_fun
      "core::option::{core::default::Default<core::option::Option<@T>>}::default"
      "core.option.Option.Insts.CoreDefaultDefault.default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 260 *)
    mk_fun
      "core::option::{core::iter::traits::collect::FromIterator<core::option::Option<@V>, \
       core::option::Option<@T>>}::from_iter"
      "core.option.FromIteratorOptionVec.from_iter";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 26 *)
    mk_fun
      "core::option::{core::iter::traits::collect::IntoIterator<core::option::Option<@T>, \
       @T, core::option::IntoIter<@T>>}::into_iter"
      "core.option.IntoIter.into_iter";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 14 *)
    mk_fun
      "core::option::{core::iter::traits::iterator::Iterator<core::option::IntoIter<@A>, \
       @A>}::next"
      "core.option.IntoIter.next";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 62 *)
    mk_fun
      "core::option::{core::ops::try_trait::FromResidual<core::option::Option<@T>, \
       core::option::Option<!>>}::from_residual"
      "core.option.FromResidual.from_residual";
    (* file: "Aeneas/Std/Core/Try.lean", line: 10 *)
    mk_fun
      "core::option::{core::ops::try_trait::Try<core::option::Option<@T>, @T, \
       core::option::Option<!>>}::branch"
      "core.option.TryOption.branch";
    (* file: "Aeneas/Std/Core/Try.lean", line: 16 *)
    mk_fun
      "core::option::{core::ops::try_trait::Try<core::option::Option<@T>, @T, \
       core::option::Option<!>>}::from_output"
      "core.option.TryOption.from_output";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 54 *)
    mk_fun
      "core::option::{core::ops::try_trait::Try<core::option::Option<@T>>}::branch"
      "core.option.Try.branch";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 34 *)
    mk_fun "core::option::{core::option::Option<&'a @T>}::copied"
      "core.option.Option.copied";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 11 *)
    mk_fun "core::option::{core::option::Option<@T>}::and_then"
      "core.option.Option.and_then";
    (* file: "Aeneas/Std/Cow.lean", line: 41 *)
    mk_fun "core::option::{core::option::Option<@T>}::as_deref"
      "core.option.Option.as_deref";
    (* file: "Aeneas/Std/Cow.lean", line: 59 *)
    mk_fun "core::option::{core::option::Option<@T>}::as_deref_mut"
      "core.option.Option.as_deref_mut";
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 81 *)
    mk_fun "core::option::{core::option::Option<@T>}::as_deref_mut_borrowed"
      "core.option.Option.as_deref_mut_borrowed";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 40 *)
    mk_fun "core::option::{core::option::Option<@T>}::as_mut"
      "core.option.Option.as_mut";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 30 *)
    mk_fun "core::option::{core::option::Option<@T>}::as_ref"
      "core.option.Option.as_ref";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 14 *)
    mk_fun "core::option::{core::option::Option<@T>}::expect"
      "core.option.Option.expect";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 276 *)
    mk_fun "core::option::{core::option::Option<@T>}::filter"
      "core.option.Option.filter";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 48 *)
    mk_fun "core::option::{core::option::Option<@T>}::get_or_insert"
      "core.option.Option.get_or_insert";
    (* file: "Aeneas/Std/Core/Core.lean", line: 98 *)
    mk_fun "core::option::{core::option::Option<@T>}::is_none"
      "core.option.Option.is_none" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 250 *)
    mk_fun "core::option::{core::option::Option<@T>}::is_none_or"
      "core.option.Option.is_none_or";
    (* file: "Aeneas/Std/Core/Core.lean", line: 102 *)
    mk_fun "core::option::{core::option::Option<@T>}::is_some"
      "core.option.Option.is_some" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 84 *)
    mk_fun "core::option::{core::option::Option<@T>}::is_some_and"
      "core.option.Option.is_some_and";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 41 *)
    mk_fun "core::option::{core::option::Option<@T>}::map"
      "core.option.Option.map";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 548 *)
    mk_fun "core::option::{core::option::Option<@T>}::map_or"
      "core.option.Option.map_or";
    (* file: "Aeneas/Std/Core/CoreOption.lean", line: 24 *)
    mk_fun "core::option::{core::option::Option<@T>}::ok_or"
      "core.option.Option.ok_or";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 530 *)
    mk_fun "core::option::{core::option::Option<@T>}::ok_or_else"
      "core.option.Option.ok_or_else";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 10 *)
    mk_fun "core::option::{core::option::Option<@T>}::or"
      "core.option.Option.or";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 285 *)
    mk_fun "core::option::{core::option::Option<@T>}::or_else"
      "core.option.Option.or_else";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 222 *)
    mk_fun "core::option::{core::option::Option<@T>}::replace"
      "core.option.Option.replace";
    (* file: "Aeneas/Std/Core/Core.lean", line: 95 *)
    mk_fun "core::option::{core::option::Option<@T>}::take"
      "core.option.Option.take" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/Core/Core.lean", line: 74 *)
    mk_fun "core::option::{core::option::Option<@T>}::unwrap"
      "core.option.Option.unwrap";
    (* file: "Aeneas/Std/Core/Core.lean", line: 83 *)
    mk_fun "core::option::{core::option::Option<@T>}::unwrap_or"
      "core.option.Option.unwrap_or" ~can_fail:false;
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 23 *)
    mk_fun "core::option::{core::option::Option<@T>}::unwrap_or_default"
      "core.option.Option.unwrap_or_default";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 19 *)
    mk_fun
      "core::option::{core::option::Option<core::option::Option<@T>>}::flatten"
      "core.option.OptionOption.flatten";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 200 *)
    mk_fun
      "core::option::{core::option::Option<core::result::Result<@T, \
       @E>>}::transpose"
      "core.option.OptionResult.transpose";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 27 *)
    mk_fun "core::panicking::assert_failed" "core.panicking.assert_failed";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 15 *)
    mk_fun "core::panicking::panic" "core.panicking.panic";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 49 *)
    mk_fun "core::panicking::panic_const::panic_const_add_overflow"
      "core.panicking.panic_const.panic_const_add_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 73 *)
    mk_fun "core::panicking::panic_const::panic_const_div_by_zero"
      "core.panicking.panic_const.panic_const_div_by_zero";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 58 *)
    mk_fun "core::panicking::panic_const::panic_const_div_overflow"
      "core.panicking.panic_const.panic_const_div_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 55 *)
    mk_fun "core::panicking::panic_const::panic_const_mul_overflow"
      "core.panicking.panic_const.panic_const_mul_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 64 *)
    mk_fun "core::panicking::panic_const::panic_const_neg_overflow"
      "core.panicking.panic_const.panic_const_neg_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 76 *)
    mk_fun "core::panicking::panic_const::panic_const_rem_by_zero"
      "core.panicking.panic_const.panic_const_rem_by_zero";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 61 *)
    mk_fun "core::panicking::panic_const::panic_const_rem_overflow"
      "core.panicking.panic_const.panic_const_rem_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 67 *)
    mk_fun "core::panicking::panic_const::panic_const_shl_overflow"
      "core.panicking.panic_const.panic_const_shl_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 70 *)
    mk_fun "core::panicking::panic_const::panic_const_shr_overflow"
      "core.panicking.panic_const.panic_const_shr_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 52 *)
    mk_fun "core::panicking::panic_const::panic_const_sub_overflow"
      "core.panicking.panic_const.panic_const_sub_overflow";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 34 *)
    mk_fun "core::panicking::panic_default_msg"
      "core.panicking.panic_default_msg";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 18 *)
    mk_fun "core::panicking::panic_fmt" "core.panicking.panic_fmt";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 21 *)
    mk_fun "core::panicking::panic_in_cleanup" "core.panicking.panic_in_cleanup";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 24 *)
    mk_fun "core::panicking::panic_no_unwind" "core.panicking.panic_no_unwind";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 43 *)
    mk_fun "core::panicking::todo_default_msg" "core.panicking.todo_default_msg";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 40 *)
    mk_fun "core::panicking::unimplemented_default_msg"
      "core.panicking.unimplemented_default_msg";
    (* file: "Aeneas/Std/Core/Panic.lean", line: 37 *)
    mk_fun "core::panicking::unreachable_default_msg"
      "core.panicking.unreachable_default_msg";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 119 *)
    mk_fun "core::result::Result::Err" "core.result.Result.Err.constructor";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 115 *)
    mk_fun "core::result::Result::Ok" "core.result.Result.Ok.constructor";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 129 *)
    mk_fun
      "core::result::Result::{core::ops::function::FnOnce<@,\
      \ (@E), core::result::Result<@T, @E>>}::call_once"
      "core.result.Result.Err.constructor.call_once";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 123 *)
    mk_fun
      "core::result::Result::{core::ops::function::FnOnce<@,\
      \ (@T), core::result::Result<@T, @E>>}::call_once"
      "core.result.Result.Ok.constructor.call_once";
    (* file: "Aeneas/Std/Core/Try.lean", line: 60 *)
    mk_fun
      "core::result::{core::cmp::PartialEq<core::result::Result<@T, @E>, \
       core::result::Result<@T, @E>>}::eq"
      "core.result.PartialEqResult.eq";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 108 *)
    mk_fun
      "core::result::{core::ops::try_trait::FromResidual<core::result::Result<@T, \
       @F>, core::result::Result<!, @E>>}::from_residual"
      "core.result.Result.Insts.CoreOpsTry_traitFromResidualResult.from_residual";
    (* file: "Aeneas/Std/Core/Try.lean", line: 20 *)
    mk_fun
      "core::result::{core::ops::try_trait::Try<core::result::Result<@T, @E>, \
       @T, core::result::Result<!, @E>>}::branch"
      "core.result.TryResult.branch";
    (* file: "Aeneas/Std/Core/Try.lean", line: 26 *)
    mk_fun
      "core::result::{core::ops::try_trait::Try<core::result::Result<@T, @E>, \
       @T, core::result::Result<!, @E>>}::from_output"
      "core.result.TryResult.from_output";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 96 *)
    mk_fun
      "core::result::{core::ops::try_trait::Try<core::result::Result<@T, \
       @E>>}::branch"
      "core.result.Result.Insts.CoreOpsTry.branch";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 19 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::err"
      "core.result.Result.err";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 116 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::expect"
      "core.result.Result.expect";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 486 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::is_err"
      "core.result.Result.is_err";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 76 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::is_ok"
      "core.result.Result.is_ok";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 609 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::is_ok_and"
      "core.result.Result.is_ok_and";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 14 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::map"
      "core.result.Result.map";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 72 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::map_err"
      "core.result.Result.map_err";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 70 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::ok"
      "core.result.Result.ok";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 22 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::unwrap"
      "core.result.Result.unwrap";
    (* file: "Aeneas/Std/Core/CoreResult.lean", line: 99 *)
    mk_fun "core::result::{core::result::Result<@T, @E>}::unwrap_or"
      "core.result.Result.unwrap_or" ~can_fail:false;
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 156 *)
    mk_fun "core::slice::cmp::{core::cmp::PartialEq<[@T], [@U]>}::eq"
      "core.slice.cmp.PartialEqSlice.eq";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 224 *)
    mk_fun "core::slice::cmp::{core::cmp::PartialEq<[@T], [@U]>}::ne"
      "core.slice.cmp.PartialEqSlice.ne";
    (* file: "Aeneas/Std/Slice.lean", line: 355 *)
    mk_fun "core::slice::index::{core::ops::index::Index<[@T], @I, @O>}::index"
      "core.slice.index.Slice.index";
    (* file: "Aeneas/Std/Slice.lean", line: 436 *)
    mk_fun
      "core::slice::index::{core::ops::index::IndexMut<[@T], @I, \
       @O>}::index_mut"
      "core.slice.index.Slice.index_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 384 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::get"
      "core.slice.index.SliceIndexRangeUsizeSlice.get";
    (* file: "Aeneas/Std/Slice.lean", line: 391 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::get_mut"
      "core.slice.index.SliceIndexRangeUsizeSlice.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 405 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::get_unchecked"
      "core.slice.index.SliceIndexRangeUsizeSlice.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 411 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::get_unchecked_mut"
      "core.slice.index.SliceIndexRangeUsizeSlice.get_unchecked_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 417 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::index"
      "core.slice.index.SliceIndexRangeUsizeSlice.index";
    (* file: "Aeneas/Std/Slice.lean", line: 423 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::Range<usize>, \
       [@T], [@T]>}::index_mut"
      "core.slice.index.SliceIndexRangeUsizeSlice.index_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 639 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::get"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.get";
    (* file: "Aeneas/Std/Slice.lean", line: 645 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::get_mut"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 664 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::get_unchecked"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 670 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::get_unchecked_mut"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.get_unchecked_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 676 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::index"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.index";
    (* file: "Aeneas/Std/Slice.lean", line: 683 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>}::index_mut"
      "core.slice.index.SliceIndexRangeFromUsizeSlice.index_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 524 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::get"
      "core.slice.index.SliceIndexRangeFullSlice.get";
    (* file: "Aeneas/Std/Slice.lean", line: 529 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::get_mut"
      "core.slice.index.SliceIndexRangeFullSlice.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 535 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::get_unchecked"
      "core.slice.index.SliceIndexRangeFullSlice.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 541 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::get_unchecked_mut"
      "core.slice.index.SliceIndexRangeFullSlice.get_unchecked_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 547 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::index"
      "core.slice.index.SliceIndexRangeFullSlice.index";
    (* file: "Aeneas/Std/Slice.lean", line: 552 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeFull, \
       [@T], [@T]>}::index_mut"
      "core.slice.index.SliceIndexRangeFullSlice.index_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 453 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::get"
      "core.slice.index.SliceIndexRangeToUsizeSlice.get";
    (* file: "Aeneas/Std/Slice.lean", line: 460 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::get_mut"
      "core.slice.index.SliceIndexRangeToUsizeSlice.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 475 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::get_unchecked"
      "core.slice.index.SliceIndexRangeToUsizeSlice.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 481 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::get_unchecked_mut"
      "core.slice.index.SliceIndexRangeToUsizeSlice.get_unchecked_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 488 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::index"
      "core.slice.index.SliceIndexRangeToUsizeSlice.index";
    (* file: "Aeneas/Std/Slice.lean", line: 495 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       [@T], [@T]>}::index_mut"
      "core.slice.index.SliceIndexRangeToUsizeSlice.index_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 584 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::get"
      "core.slice.index.Usize.get";
    (* file: "Aeneas/Std/Slice.lean", line: 589 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::get_mut"
      "core.slice.index.Usize.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 594 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::get_unchecked"
      "core.slice.index.Usize.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 600 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::get_unchecked_mut"
      "core.slice.index.Usize.get_unchecked_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 606 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::index"
      "core.slice.index.Usize.index";
    (* file: "Aeneas/Std/Slice.lean", line: 610 *)
    mk_fun
      "core::slice::index::{core::slice::index::SliceIndex<usize, [@T], \
       @T>}::index_mut"
      "core.slice.index.Usize.index_mut";
    (* file: "Aeneas/Std/IteratorClone.lean", line: 10 *)
    mk_fun
      "core::slice::iter::{core::clone::Clone<core::slice::iter::Iter<'0, \
       @T>>}::clone"
      "core.slice.iter.Iter.clone";
    (* file: "Aeneas/Std/SliceIter.lean", line: 195 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::collect::IntoIterator<&'a [@T], \
       &'a @T, core::slice::iter::Iter<'a, @T>>}::into_iter"
      "SharedSlice.Insts.CoreIterTraitsCollectIntoIteratorSharedIter.into_iter";
    (* file: "Aeneas/Std/SliceIter.lean", line: 182 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::collect::IntoIterator<&'a mut \
       [@T], &'a mut @T, core::slice::iter::IterMut<'a, @T>>}::into_iter"
      "MutASlice.Insts.CoreIterTraitsCollectIntoIteratorMutATIterMut.into_iter";
    (* file: "Aeneas/Std/SliceIter.lean", line: 94 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::double_ended::DoubleEndedIterator<core::slice::iter::Iter<'a, \
       @T>, &'_ @T>}::next_back"
      "core.slice.iter.IteratorSliceIter.next_back";
    (* file: "Aeneas/Std/SliceChunks.lean", line: 27 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, \
       @T>, &'a [@T]>}::next"
      "core.slice.iter.IteratorChunks.next";
    (* file: "Aeneas/Std/SliceChunks.lean", line: 41 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, \
       @T>, &'a [@T]>}::size_hint"
      "core.slice.iter.IteratorChunks.size_hint";
    (* file: "Aeneas/Std/SliceIter.lean", line: 221 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExact<'a, \
       @T>, &'a [@T]>}::next"
      "core.slice.iter.IteratorChunksExact.next";
    (* file: "Aeneas/Std/SliceIter.lean", line: 231 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExact<'a, \
       @T>, &'a [@T]>}::size_hint"
      "core.slice.iter.IteratorChunksExact.size_hint";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 66 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExactMut<'a, \
       @T>, &'a mut [@T]>}::next"
      "core.slice.iter.IteratorChunksExactMut.next";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 51 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::ChunksMut<'a, \
       @T>, &'a mut [@T]>}::next"
      "core.slice.iter.IteratorChunksMut.next";
    (* file: "Aeneas/Std/IteratorQuantifiers.lean", line: 33 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::all"
      "core.slice.iter.IteratorSliceIter.all";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 300 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::any"
      "core.slice.iter.IteratorSliceIter.any";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 53 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::find"
      "core.slice.iter.IteratorSliceIter.find";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 322 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::find_map"
      "core.slice.iter.IteratorSliceIter.find_map";
    (* file: "Aeneas/Std/IteratorFold.lean", line: 26 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::fold"
      "core.slice.iter.IteratorSliceIter.fold";
    (* file: "Aeneas/Std/IteratorLast.lean", line: 52 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::last"
      "core.slice.iter.IteratorSliceIter.last";
    (* file: "Aeneas/Std/SliceIter.lean", line: 69 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::next"
      "core.slice.iter.IteratorSliceIter.next";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 85 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::position"
      "core.slice.iter.IteratorSliceIter.position";
    (* file: "Aeneas/Std/ReversePosition.lean", line: 60 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::rposition"
      "core.slice.iter.IteratorSliceIter.rposition";
    (* file: "Aeneas/Std/SliceIter.lean", line: 118 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, \
       @T>, &'a @T>}::size_hint"
      "core.slice.iter.IteratorSliceIter.size_hint";
    (* file: "Aeneas/Std/SliceIter.lean", line: 46 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::IterMut<'a, \
       @T>, &'a mut @T>}::next"
      "core.slice.iter.IteratorIterMut.next";
    (* file: "Aeneas/Std/SliceWindows.lean", line: 22 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, \
       @T>, &'a [@T]>}::next"
      "core.slice.iter.IteratorWindows.next";
    (* file: "Aeneas/Std/SliceWindows.lean", line: 34 *)
    mk_fun
      "core::slice::iter::{core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, \
       @T>, &'a [@T]>}::size_hint"
      "core.slice.iter.IteratorWindows.size_hint";
    (* file: "Aeneas/Std/SliceIter.lean", line: 215 *)
    mk_fun
      "core::slice::iter::{core::slice::iter::ChunksExact<'a, @T>}::remainder"
      "core.slice.iter.ChunksExact.getRemainder";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 69 *)
    mk_fun "core::slice::{[@T]}::as_chunks" "core.slice.Slice.as_chunks";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 140 *)
    mk_fun "core::slice::{[@T]}::as_chunks_mut" "core.slice.Slice.as_chunks_mut";
    (* file: "Aeneas/Std/SliceSearch.lean", line: 48 *)
    mk_fun "core::slice::{[@T]}::binary_search" "core.slice.Slice.binary_search";
    (* file: "Aeneas/Std/SliceSearch.lean", line: 35 *)
    mk_fun "core::slice::{[@T]}::binary_search_by"
      "core.slice.Slice.binary_search_by";
    (* file: "Aeneas/Std/SliceSearchByKey.lean", line: 20 *)
    mk_fun "core::slice::{[@T]}::binary_search_by_key"
      "core.slice.Slice.binary_search_by_key";
    (* file: "Aeneas/Std/SliceChunks.lean", line: 16 *)
    mk_fun "core::slice::{[@T]}::chunks" "core.slice.Slice.chunks";
    (* file: "Aeneas/Std/SliceIter.lean", line: 294 *)
    mk_fun "core::slice::{[@T]}::chunks_exact" "core.slice.Slice.chunks_exact";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 45 *)
    mk_fun "core::slice::{[@T]}::chunks_exact_mut"
      "core.slice.Slice.chunks_exact_mut";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 39 *)
    mk_fun "core::slice::{[@T]}::chunks_mut" "core.slice.Slice.chunks_mut";
    (* file: "Aeneas/Std/SliceIter.lean", line: 41 *)
    mk_fun "core::slice::{[@T]}::contains" "core.slice.Slice.contains";
    (* file: "Aeneas/Std/Slice.lean", line: 633 *)
    mk_fun "core::slice::{[@T]}::copy_from_slice"
      "core.slice.Slice.copy_from_slice";
    (* file: "Aeneas/Std/SliceEnds.lean", line: 9 *)
    mk_fun "core::slice::{[@T]}::ends_with" "core.slice.Slice.ends_with";
    (* file: "Aeneas/Std/Slice.lean", line: 1072 *)
    mk_fun "core::slice::{[@T]}::fill" "core.slice.Slice.fill";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 23 *)
    mk_fun "core::slice::{[@T]}::first" "core.slice.Slice.first";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 304 *)
    mk_fun "core::slice::{[@T]}::first_chunk" "core.slice.Slice.first_chunk";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 353 *)
    mk_fun "core::slice::{[@T]}::first_chunk_mut"
      "core.slice.Slice.first_chunk_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 361 *)
    mk_fun "core::slice::{[@T]}::get" "core.slice.Slice.get";
    (* file: "Aeneas/Std/Slice.lean", line: 378 *)
    mk_fun "core::slice::{[@T]}::get_mut" "core.slice.Slice.get_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 369 *)
    mk_fun "core::slice::{[@T]}::get_unchecked" "core.slice.Slice.get_unchecked";
    (* file: "Aeneas/Std/Slice.lean", line: 123 *)
    mk_fun "core::slice::{[@T]}::is_empty" "core.slice.Slice.is_empty";
    (* file: "Aeneas/Std/SliceSorted.lean", line: 27 *)
    mk_fun "core::slice::{[@T]}::is_sorted_by_key"
      "core.slice.Slice.is_sorted_by_key";
    (* file: "Aeneas/Std/SliceIter.lean", line: 37 *)
    mk_fun "core::slice::{[@T]}::iter" "core.slice.Slice.iter";
    (* file: "Aeneas/Std/SliceIter.lean", line: 64 *)
    mk_fun "core::slice::{[@T]}::iter_mut" "core.slice.Slice.iter_mut";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 311 *)
    mk_fun "core::slice::{[@T]}::last_chunk" "core.slice.Slice.last_chunk";
    (* file: "Aeneas/Std/SliceEnds.lean", line: 28 *)
    mk_fun "core::slice::{[@T]}::last_mut" "core.slice.Slice.last_mut";
    (* file: "Aeneas/Std/Slice.lean", line: 52 *)
    mk_fun "core::slice::{[@T]}::len" "Slice.len" ~can_fail:false ~lift:false;
    (* file: "Aeneas/Std/SlicePartition.lean", line: 33 *)
    mk_fun "core::slice::{[@T]}::partition_point"
      "core.slice.Slice.partition_point";
    (* file: "Aeneas/Std/Slice.lean", line: 342 *)
    mk_fun "core::slice::{[@T]}::reverse" "core.slice.Slice.reverse"
      ~can_fail:false;
    (* file: "Aeneas/Std/SliceSort.lean", line: 42 *)
    mk_fun "core::slice::{[@T]}::sort_unstable" "core.slice.Slice.sort_unstable";
    (* file: "Aeneas/Std/SliceSortByKey.lean", line: 66 *)
    mk_fun "core::slice::{[@T]}::sort_unstable_by_key"
      "core.slice.Slice.sort_unstable_by_key";
    (* file: "Aeneas/Std/Slice.lean", line: 737 *)
    mk_fun "core::slice::{[@T]}::split_at" "core.slice.Slice.split_at";
    (* file: "Aeneas/Std/Slice.lean", line: 748 *)
    mk_fun "core::slice::{[@T]}::split_at_checked"
      "core.slice.Slice.split_at_checked";
    (* file: "Aeneas/Std/Slice.lean", line: 756 *)
    mk_fun "core::slice::{[@T]}::split_at_mut" "core.slice.Slice.split_at_mut";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 62 *)
    mk_fun "core::slice::{[@T]}::split_first" "core.slice.Slice.split_first";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 318 *)
    mk_fun "core::slice::{[@T]}::split_first_chunk"
      "core.slice.Slice.split_first_chunk";
    (* file: "Aeneas/Std/SliceEnds.lean", line: 19 *)
    mk_fun "core::slice::{[@T]}::split_last_chunk"
      "core.slice.Slice.split_last_chunk";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 429 *)
    mk_fun "core::slice::{[@T]}::starts_with" "core.slice.Slice.starts_with";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 36 *)
    mk_fun "core::slice::{[@T]}::strip_prefix" "core.slice.Slice.strip_prefix";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 46 *)
    mk_fun "core::slice::{[@T]}::strip_suffix" "core.slice.Slice.strip_suffix";
    (* file: "Aeneas/Std/Slice.lean", line: 816 *)
    mk_fun "core::slice::{[@T]}::swap" "core.slice.Slice.swap";
    (* file: "Aeneas/Std/SliceWindows.lean", line: 16 *)
    mk_fun "core::slice::{[@T]}::windows" "core.slice.Slice.windows";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 388 *)
    mk_fun
      "core::slice::{[@T]}::{core::ops::function::FnOnce<@,\
      \ (&'0 mut [@T]), core::option::Option<&'0 mut [@T; @N]>>}::call_once"
      "core.ops.function.LendingSlice.call_once";
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 86 *)
    mk_fun "core::slice::{core::default::Default<&'0 mut [@T]>}::default"
      "MutSlice.Insts.CoreDefaultDefault.default";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 20 *)
    mk_fun "core::slice::{core::slice::SlicePattern<[@T; @N], @T>}::as_slice"
      "Array.Insts.CoreSliceSlicePattern.as_slice";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 12 *)
    mk_fun "core::slice::{core::slice::SlicePattern<[@T], @T>}::as_slice"
      "Slice.Insts.CoreSliceSlicePattern.as_slice";
    (* file: "Aeneas/Std/StringIter.lean", line: 131 *)
    mk_fun
      "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, \
       u8>}::all"
      "core.str.iter.IteratorBytes.all";
    (* file: "Aeneas/Std/StringIter.lean", line: 95 *)
    mk_fun
      "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, \
       u8>}::next"
      "core.str.iter.IteratorBytes.next";
    (* file: "Aeneas/Std/StringIter.lean", line: 107 *)
    mk_fun
      "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, \
       u8>}::size_hint"
      "core.str.iter.IteratorBytes.size_hint";
    (* file: "Aeneas/Std/StringIter.lean", line: 18 *)
    mk_fun
      "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, \
       char>}::collect"
      "core.str.iter.IteratorChars.collect";
    (* file: "Aeneas/Std/StringIter.lean", line: 14 *)
    mk_fun
      "core::str::iter::{core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, \
       char>}::next"
      "core.str.iter.IteratorChars.next";
    (* file: "Aeneas/Std/String.lean", line: 59 *)
    mk_fun "core::str::traits::{core::cmp::Ord<str>}::cmp"
      "core.str.traits.OrdStr.cmp";
    (* file: "Aeneas/Std/String.lean", line: 46 *)
    mk_fun "core::str::traits::{core::cmp::PartialEq<str, str>}::eq"
      "core.str.traits.PartialEqStr.eq";
    (* file: "Aeneas/Std/StringRange.lean", line: 13 *)
    mk_fun "core::str::traits::{core::ops::index::Index<str, @I, @O>}::index"
      "core.str.traits.Str.index";
    (* file: "Aeneas/Std/StringRange.lean", line: 86 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::get"
      "core.str.traits.SliceIndexRangeFromUsizeStr.get";
    (* file: "Aeneas/Std/StringRange.lean", line: 91 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::get_mut"
      "core.str.traits.SliceIndexRangeFromUsizeStr.get_mut";
    (* file: "Aeneas/Std/StringRange.lean", line: 106 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::get_unchecked"
      "core.str.traits.SliceIndexRangeFromUsizeStr.get_unchecked";
    (* file: "Aeneas/Std/StringRange.lean", line: 111 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::get_unchecked_mut"
      "core.str.traits.SliceIndexRangeFromUsizeStr.get_unchecked_mut";
    (* file: "Aeneas/Std/StringRange.lean", line: 96 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::index"
      "core.str.traits.SliceIndexRangeFromUsizeStr.index";
    (* file: "Aeneas/Std/StringRange.lean", line: 101 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       str, str>}::index_mut"
      "core.str.traits.SliceIndexRangeFromUsizeStr.index_mut";
    (* file: "Aeneas/Std/StringRange.lean", line: 56 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::get"
      "core.str.traits.SliceIndexRangeToUsizeStr.get";
    (* file: "Aeneas/Std/StringRange.lean", line: 61 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::get_mut"
      "core.str.traits.SliceIndexRangeToUsizeStr.get_mut";
    (* file: "Aeneas/Std/StringRange.lean", line: 76 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::get_unchecked"
      "core.str.traits.SliceIndexRangeToUsizeStr.get_unchecked";
    (* file: "Aeneas/Std/StringRange.lean", line: 81 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::get_unchecked_mut"
      "core.str.traits.SliceIndexRangeToUsizeStr.get_unchecked_mut";
    (* file: "Aeneas/Std/StringRange.lean", line: 66 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::index"
      "core.str.traits.SliceIndexRangeToUsizeStr.index";
    (* file: "Aeneas/Std/StringRange.lean", line: 71 *)
    mk_fun
      "core::str::traits::{core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, \
       str, str>}::index_mut"
      "core.str.traits.SliceIndexRangeToUsizeStr.index_mut";
    (* file: "Aeneas/Std/StringIter.lean", line: 35 *)
    mk_fun "core::str::{str}::as_bytes" "core.str.Str.as_bytes";
    (* file: "Aeneas/Std/StringIter.lean", line: 88 *)
    mk_fun "core::str::{str}::bytes" "core.str.Str.bytes";
    (* file: "Aeneas/Std/StringIter.lean", line: 31 *)
    mk_fun "core::str::{str}::chars" "core.str.Str.chars";
    (* file: "Aeneas/Std/StringPattern.lean", line: 96 *)
    mk_fun "core::str::{str}::contains" "core.str.Str.contains";
    (* file: "Aeneas/Std/StringPattern.lean", line: 88 *)
    mk_fun "core::str::{str}::ends_with" "core.str.Str.ends_with";
    (* file: "Aeneas/Std/StringPattern.lean", line: 114 *)
    mk_fun "core::str::{str}::eq_ignore_ascii_case"
      "core.str.Str.eq_ignore_ascii_case";
    (* file: "Aeneas/Std/StringRange.lean", line: 8 *)
    mk_fun "core::str::{str}::get" "core.str.Str.get";
    (* file: "Aeneas/Std/StringIter.lean", line: 38 *)
    mk_fun "core::str::{str}::is_empty" "core.str.Str.is_empty";
    (* file: "Aeneas/Std/StringIter.lean", line: 154 *)
    mk_fun "core::str::{str}::len" "core.str.Str.len";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 13 *)
    mk_fun "core::str::{str}::parse" "core.str.Str.parse";
    (* file: "Aeneas/Std/StringIter.lean", line: 49 *)
    mk_fun "core::str::{str}::split_at" "core.str.Str.split_at";
    (* file: "Aeneas/Std/StringIter.lean", line: 64 *)
    mk_fun "core::str::{str}::split_at_checked" "core.str.Str.split_at_checked";
    (* file: "Aeneas/Std/StringPattern.lean", line: 100 *)
    mk_fun "core::str::{str}::split_once" "core.str.Str.split_once";
    (* file: "Aeneas/Std/StringPattern.lean", line: 82 *)
    mk_fun "core::str::{str}::starts_with" "core.str.Str.starts_with";
    (* file: "Aeneas/Std/StringPattern.lean", line: 92 *)
    mk_fun "core::str::{str}::strip_prefix" "core.str.Str.strip_prefix";
    (* file: "Aeneas/Std/StringPattern.lean", line: 106 *)
    mk_fun "core::str::{str}::trim_start_matches"
      "core.str.Str.trim_start_matches";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 18 *)
    mk_fun "core::tuple::{core::cmp::Ord<(@U, @T)>}::cmp"
      "core.tuple.OrdPair.cmp";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 97 *)
    mk_fun "core::tuple::{core::cmp::Ord<(@V, @U, @T)>}::cmp"
      "core.tuple.OrdTriple.cmp";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 311 *)
    mk_fun "core::tuple::{core::cmp::PartialEq<(@U, @T), (@U, @T)>}::eq"
      "core.tuple.PartialEqPair.eq";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 319 *)
    mk_fun "core::tuple::{core::cmp::PartialEq<(@U, @T), (@U, @T)>}::ne"
      "core.tuple.PartialEqPair.ne";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 58 *)
    mk_fun "core::tuple::{core::cmp::PartialEq<(@V, @U, @T), (@V, @U, @T)>}::eq"
      "core.tuple.PartialEqTriple.eq";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 64 *)
    mk_fun "core::tuple::{core::cmp::PartialEq<(@V, @U, @T), (@V, @U, @T)>}::ne"
      "core.tuple.PartialEqTriple.ne";
    (* file: "Aeneas/Std/Core/TupleEq.lean", line: 10 *)
    mk_fun
      "core::tuple::{core::cmp::PartialEq<(@X, @W, @V, @U, @T), (@X, @W, @V, \
       @U, @T)>}::eq"
      "core.tuple.PartialEqTuple5.eq";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 49 *)
    mk_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::ge"
      "core.tuple.PartialOrdPair.ge";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 42 *)
    mk_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::gt"
      "core.tuple.PartialOrdPair.gt";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 35 *)
    mk_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::le"
      "core.tuple.PartialOrdPair.le";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 28 *)
    mk_fun "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::lt"
      "core.tuple.PartialOrdPair.lt";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 11 *)
    mk_fun
      "core::tuple::{core::cmp::PartialOrd<(@U, @T), (@U, @T)>}::partial_cmp"
      "core.tuple.PartialOrdPair.partial_cmp";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 88 *)
    mk_fun
      "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, @T)>}::le"
      "core.tuple.PartialOrdTriple.le";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 79 *)
    mk_fun
      "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, @T)>}::lt"
      "core.tuple.PartialOrdTriple.lt";
    (* file: "Aeneas/Std/Core/TupleOrd.lean", line: 70 *)
    mk_fun
      "core::tuple::{core::cmp::PartialOrd<(@V, @U, @T), (@V, @U, \
       @T)>}::partial_cmp"
      "core.tuple.PartialOrdTriple.partial_cmp";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 111 *)
    mk_fun "fearless_simd::aeneas::add" "FearlessSimd.add" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 18 *)
    mk_fun "fearless_simd::aeneas::avx2" "FearlessSimd.avx2" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 73 *)
    mk_fun "fearless_simd::aeneas::bits16" "FearlessSimd.bits16" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 76 *)
    mk_fun "fearless_simd::aeneas::bits32" "FearlessSimd.bits32" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 85 *)
    mk_fun "fearless_simd::aeneas::both" "FearlessSimd.both" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 48 *)
    mk_fun "fearless_simd::aeneas::bytes16" "FearlessSimd.bytes16";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 53 *)
    mk_fun "fearless_simd::aeneas::bytes32" "FearlessSimd.bytes32";
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 135 *)
    mk_fun "fearless_simd::aeneas::doubleWordBytes"
      "FearlessSimd.doubleWordBytes" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 118 *)
    mk_fun "fearless_simd::aeneas::eitherMask" "FearlessSimd.eitherMask"
      ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 67 *)
    mk_fun "fearless_simd::aeneas::eq16" "FearlessSimd.eq16" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 70 *)
    mk_fun "fearless_simd::aeneas::eq32" "FearlessSimd.eq32" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 121 *)
    mk_fun "fearless_simd::aeneas::equalBytes" "FearlessSimd.equalBytes"
      ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 99 *)
    mk_fun "fearless_simd::aeneas::extend" "FearlessSimd.extend" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 79 *)
    mk_fun "fearless_simd::aeneas::gt" "FearlessSimd.gt" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 104 *)
    mk_fun "fearless_simd::aeneas::join" "FearlessSimd.join" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 82 *)
    mk_fun "fearless_simd::aeneas::lt" "FearlessSimd.lt" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 108 *)
    mk_fun "fearless_simd::aeneas::mul" "FearlessSimd.mul" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 88 *)
    mk_fun "fearless_simd::aeneas::orByte" "FearlessSimd.orByte" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 91 *)
    mk_fun "fearless_simd::aeneas::select" "FearlessSimd.select" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 124 *)
    mk_fun "fearless_simd::aeneas::splat32" "FearlessSimd.splat32"
      ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 127 *)
    mk_fun "fearless_simd::aeneas::splat64" "FearlessSimd.splat64"
      ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 21 *)
    mk_fun "fearless_simd::aeneas::sse2" "FearlessSimd.sse2" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 114 *)
    mk_fun "fearless_simd::aeneas::sum" "FearlessSimd.sum" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 94 *)
    mk_fun "fearless_simd::aeneas::widen" "FearlessSimd.widen" ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 131 *)
    mk_fun "fearless_simd::aeneas::wordBytes" "FearlessSimd.wordBytes"
      ~can_fail:false;
    (* file: "Aeneas/Std/FearlessSimd.lean", line: 58 *)
    mk_fun "fearless_simd::aeneas::words" "FearlessSimd.words";
    (* file: "Aeneas/Std/HashMap.lean", line: 124 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::Entry<'a, \
       @K, @V, @A>}::or_insert"
      "std.collections.hash.map.Entry.or_insert"
      ~keep_params:(Some [ true; true; false ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 236 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, \
       @V, @S, @A>}::contains_key"
      "std.collections.hash.map.HashMap.contains_key"
      ~keep_params:(Some [ true; true; false; false; true; false ])
      ~keep_trait_clauses:(Some [ false; false; false; true; false; true ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 112 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, \
       @V, @S, @A>}::entry"
      "std.collections.hash.map.HashMap.entry"
      ~keep_params:(Some [ true; true; false; false; false ])
      ~keep_trait_clauses:(Some [ true; false; false ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 45 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, \
       @V, @S, @A>}::get"
      "std.collections.hash.map.HashMap.get"
      ~keep_params:(Some [ true; true; false; false; true; false ])
      ~keep_trait_clauses:(Some [ false; false; false; true; false; true ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 31 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, \
       @V, @S, @A>}::is_empty"
      "std.collections.hash.map.HashMap.is_empty"
      ~keep_params:(Some [ true; true; false; false ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 23 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::HashMap<@K, \
       @V, @S, @A>}::len"
      "std.collections.hash.map.HashMap.len"
      ~keep_params:(Some [ true; true; false; false ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 134 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::OccupiedEntry<'a, \
       @K, @V, @A>}::into_mut"
      "std.collections.hash.map.OccupiedEntry.into_mut"
      ~keep_params:(Some [ true; true; false ]);
    (* file: "Aeneas/Std/HashMap.lean", line: 145 *)
    mk_fun
      "std::collections::hash::map::{std::collections::hash::map::VacantEntry<'a, \
       @K, @V, @A>}::insert"
      "std.collections.hash.map.VacantEntry.insert"
      ~keep_params:(Some [ true; true; false ]);
    (* file: "Aeneas/Std/HashSet.lean", line: 29 *)
    mk_fun
      "std::collections::hash::set::{std::collections::hash::set::HashSet<@T, \
       @S, @A>}::contains"
      "std.collections.hash.set.HashSet.contains"
      ~keep_params:(Some [ true; false; false; true; false ])
      ~keep_trait_clauses:(Some [ false; false; false; true; false; true ]);
    (* file: "Aeneas/Std/HashSet.lean", line: 53 *)
    mk_fun
      "std::collections::hash::set::{std::collections::hash::set::HashSet<@T, \
       @S, @A>}::insert"
      "std.collections.hash.set.HashSet.insert"
      ~keep_params:(Some [ true; false; false; false ])
      ~keep_trait_clauses:(Some [ true; false; false ]);
    (* file: "Aeneas/Std/HashSet.lean", line: 39 *)
    mk_fun
      "std::collections::hash::set::{std::collections::hash::set::HashSet<@T, \
       @S, @A>}::len"
      "std.collections.hash.set.HashSet.len"
      ~keep_params:(Some [ true; false; false ]);
    (* file: "Aeneas/Std/Std/Io.lean", line: 7 *)
    mk_fun "std::io::stdio::_print" "std.io.stdio._print";
  ]

let lean_builtin_trait_decls =
  [
    (* file: "Aeneas/Std/Cow.lean", line: 14 *)
    mk_trait_decl "alloc::borrow::ToOwned" "alloc.borrow.ToOwned"
      ~parent_clauses:[ "coreborrowBorrowInst" ]
      ~methods:[ ("to_owned", "to_owned") ];
    (* file: "Aeneas/Std/BTreeMap.lean", line: 17 *)
    mk_trait_decl "core::alloc::AllocatorClone" "core.alloc.AllocatorClone"
      ~parent_clauses:[ "cloneCloneInst" ];
    (* file: "Aeneas/Std/Core/Alloc.lean", line: 13 *)
    mk_trait_decl "core::alloc::global::GlobalAlloc"
      "core.alloc.global.GlobalAlloc"
      ~methods:[ ("alloc", "alloc"); ("dealloc", "dealloc") ];
    (* file: "Aeneas/Std/Core/Borrow.lean", line: 12 *)
    mk_trait_decl "core::borrow::Borrow" "core.borrow.Borrow"
      ~methods:[ ("borrow", "borrow") ];
    (* file: "Aeneas/Std/Core/Core.lean", line: 22 *)
    mk_trait_decl "core::clone::Clone" "core.clone.Clone"
      ~methods:[ ("clone", "clone"); ("clone_from", "clone_from") ]
      ~default_methods:[ "clone_from" ];
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 18 *)
    mk_trait_decl "core::cmp::Eq" "core.cmp.Eq"
      ~parent_clauses:[ "partialEqInst" ]
      ~methods:[ ("assert_fields_are_eq", "assert_fields_are_eq") ];
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 165 *)
    mk_trait_decl "core::cmp::Ord" "core.cmp.Ord"
      ~parent_clauses:[ "eqInst"; "partialOrdInst" ]
      ~methods:
        [ ("cmp", "cmp"); ("max", "max"); ("min", "min"); ("clamp", "clamp") ];
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 13 *)
    mk_trait_decl "core::cmp::PartialEq" "core.cmp.PartialEq"
      ~methods:[ ("eq", "eq"); ("ne", "ne") ];
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 91 *)
    mk_trait_decl "core::cmp::PartialOrd" "core.cmp.PartialOrd"
      ~parent_clauses:[ "partialEqInst" ]
      ~methods:
        [
          ("partial_cmp", "partial_cmp");
          ("lt", "lt");
          ("le", "le");
          ("gt", "gt");
          ("ge", "ge");
        ];
    (* file: "Aeneas/Std/Core/Convert.lean", line: 71 *)
    mk_trait_decl "core::convert::AsMut" "core.convert.AsMut"
      ~methods:[ ("as_mut", "as_mut") ];
    (* file: "Aeneas/Std/Core/Convert.lean", line: 27 *)
    mk_trait_decl "core::convert::AsRef" "core.convert.AsRef"
      ~methods:[ ("as_ref", "as_ref") ];
    (* file: "Aeneas/Std/Core/Core.lean", line: 18 *)
    mk_trait_decl "core::convert::From" "core.convert.From"
      ~methods:[ ("from", "from") ];
    (* file: "Aeneas/Std/Core/Convert.lean", line: 12 *)
    mk_trait_decl "core::convert::Into" "core.convert.Into"
      ~methods:[ ("into", "into") ];
    (* file: "Aeneas/Std/Core/Convert.lean", line: 39 *)
    mk_trait_decl "core::convert::TryFrom" "core.convert.TryFrom"
      ~methods:[ ("try_from", "try_from") ];
    (* file: "Aeneas/Std/Core/Convert.lean", line: 49 *)
    mk_trait_decl "core::convert::TryInto" "core.convert.TryInto"
      ~methods:[ ("try_into", "try_into") ];
    (* file: "Aeneas/Std/Core/Default.lean", line: 8 *)
    mk_trait_decl "core::default::Default" "core.default.Default"
      ~methods:[ ("default", "default") ];
    (* file: "Aeneas/Std/Core/Error.lean", line: 7 *)
    mk_trait_decl "core::error::Error" "core.error.Error"
      ~parent_clauses:[ "fmtDebugInst"; "fmtDisplayInst" ];
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 17 *)
    mk_trait_decl "core::fmt::Debug" "core.fmt.Debug"
      ~methods:[ ("fmt", "fmt") ];
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 70 *)
    mk_trait_decl "core::fmt::Display" "core.fmt.Display"
      ~methods:[ ("fmt", "fmt") ];
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 74 *)
    mk_trait_decl "core::fmt::LowerHex" "core.fmt.LowerHex"
      ~methods:[ ("fmt", "fmt") ];
    (* file: "Aeneas/Std/Core/Hash.lean", line: 13 *)
    mk_trait_decl "core::hash::Hash" "core.hash.Hash"
      ~methods:[ ("hash", "hash") ];
    (* file: "Aeneas/Std/Core/Hash.lean", line: 8 *)
    mk_trait_decl "core::hash::Hasher" "core.hash.Hasher"
      ~methods:[ ("finish", "finish"); ("write", "write") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 36 *)
    mk_trait_decl "core::iter::adapters::zip::TrustedRandomAccessNoCoerce"
      "core.iter.adapters.zip.TrustedRandomAccessNoCoerce"
      ~consts:[ ("MAY_HAVE_SIDE_EFFECT", "MAY_HAVE_SIDE_EFFECT") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 23 *)
    mk_trait_decl "core::iter::range::Step" "core.iter.range.Step"
      ~parent_clauses:[ "cloneInst"; "partialOrdInst" ]
      ~methods:
        [
          ("steps_between", "steps_between");
          ("forward_checked", "forward_checked");
          ("backward_checked", "backward_checked");
          ("forward_overflowing", "forward_overflowing");
          ("backward_overflowing", "backward_overflowing");
        ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 187 *)
    mk_trait_decl "core::iter::traits::accum::Product"
      "core.iter.traits.accum.Product"
      ~methods:[ ("product", "product") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 183 *)
    mk_trait_decl "core::iter::traits::accum::Sum" "core.iter.traits.accum.Sum"
      ~methods:[ ("sum", "sum") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 230 *)
    mk_trait_decl "core::iter::traits::collect::Extend"
      "core.iter.traits.collect.Extend"
      ~methods:[ ("extend", "extend") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 198 *)
    mk_trait_decl "core::iter::traits::collect::FromIterator"
      "core.iter.traits.collect.FromIterator"
      ~methods:[ ("from_iter", "from_iter") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 191 *)
    mk_trait_decl "core::iter::traits::collect::IntoIterator"
      "core.iter.traits.collect.IntoIterator" ~parent_clauses:[ "iteratorInst" ]
      ~methods:[ ("into_iter", "into_iter") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 235 *)
    mk_trait_decl "core::iter::traits::double_ended::DoubleEndedIterator"
      "core.iter.traits.double_ended.DoubleEndedIterator"
      ~parent_clauses:[ "iteratorInst" ]
      ~methods:[ ("next_back", "next_back") ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 241 *)
    mk_trait_decl "core::iter::traits::exact_size::ExactSizeIterator"
      "core.iter.traits.exact_size.ExactSizeIterator"
      ~parent_clauses:[ "iteratorInst" ];
    (* file: "Aeneas/Std/Core/Iter.lean", line: 94 *)
    mk_trait_decl "core::iter::traits::iterator::Iterator"
      "core.iter.traits.iterator.Iterator"
      ~methods:
        [
          ("next", "next");
          ("step_by", "step_by");
          ("enumerate", "enumerate");
          ("take", "take");
          ("size_hint", "size_hint");
        ];
    (* file: "Aeneas/Std/Core/Core.lean", line: 42 *)
    mk_trait_decl "core::marker::Copy" "core.marker.Copy"
      ~parent_clauses:[ "cloneInst" ];
    (* file: "Aeneas/Std/Core/Discriminant.lean", line: 10 *)
    mk_trait_decl "core::marker::DiscriminantKind" "DiscriminantKind"
      ~parent_clauses:
        [
          "cloneInst";
          "copyInst";
          "debugInst";
          "partialEqInst";
          "eqInst";
          "hashInst";
        ]
      ~types:[ ("Discriminant", "Discriminant") ];
    (* file: "Aeneas/Std/Core/Marker.lean", line: 10 *)
    mk_trait_decl "core::marker::Freeze" "core.marker.Freeze";
    (* file: "Aeneas/Std/Core/Marker.lean", line: 7 *)
    mk_trait_decl "core::marker::StructuralPartialEq"
      "core.marker.StructuralPartialEq";
    (* file: "Aeneas/Std/Scalar/NonZero.lean", line: 11 *)
    mk_trait_decl "core::num::nonzero::ZeroablePrimitive"
      "core.num.nonzero.ZeroablePrimitive"
      ~parent_clauses:[ "markerCopyInst"; "markerCopySelfNonZeroInnerInst" ]
      ~methods:[ ("toInner", "toInner"); ("fromInner", "fromInner") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 31 *)
    mk_trait_decl "core::ops::bit::BitAnd" "core.ops.bit.BitAnd"
      ~methods:[ ("bitand", "bitand") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 22 *)
    mk_trait_decl "core::ops::deref::Deref" "core.ops.deref.Deref"
      ~methods:[ ("deref", "deref") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 26 *)
    mk_trait_decl "core::ops::deref::DerefMut" "core.ops.deref.DerefMut"
      ~parent_clauses:[ "derefInst" ]
      ~methods:[ ("deref_mut", "deref_mut") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 35 *)
    mk_trait_decl "core::ops::drop::Drop" "core.ops.drop.Drop"
      ~methods:[ ("drop", "drop") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 108 *)
    mk_trait_decl "core::ops::function::Fn" "core.ops.function.Fn"
      ~parent_clauses:[ "FnMutInst" ]
      ~methods:[ ("call", "call") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 48 *)
    mk_trait_decl "core::ops::function::FnMut" "core.ops.function.FnMut"
      ~parent_clauses:[ "FnOnceInst" ]
      ~methods:[ ("call_mut", "call_mut") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 44 *)
    mk_trait_decl "core::ops::function::FnOnce" "core.ops.function.FnOnce"
      ~methods:[ ("call_once", "call_once") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 13 *)
    mk_trait_decl "core::ops::index::Index" "core.ops.index.Index"
      ~methods:[ ("index", "index") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 17 *)
    mk_trait_decl "core::ops::index::IndexMut" "core.ops.index.IndexMut"
      ~parent_clauses:[ "indexInst" ]
      ~methods:[ ("index_mut", "index_mut") ];
    (* file: "Aeneas/Std/RangeBounds.lean", line: 19 *)
    mk_trait_decl "core::ops::range::RangeBounds" "core.ops.range.RangeBounds"
      ~methods:[ ("start_bound", "start_bound"); ("end_bound", "end_bound") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 168 *)
    mk_trait_decl "core::ops::try_trait::FromResidual"
      "core.ops.try_trait.FromResidual"
      ~methods:[ ("from_residual", "from_residual") ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 183 *)
    mk_trait_decl "core::ops::try_trait::Residual" "core.ops.try_trait.Residual"
      ~parent_clauses:[ "TryInst" ];
    (* file: "Aeneas/Std/Core/Ops.lean", line: 177 *)
    mk_trait_decl "core::ops::try_trait::Try" "core.ops.try_trait.Try"
      ~parent_clauses:[ "FromResidualInst" ]
      ~methods:[ ("from_output", "from_output"); ("branch", "branch") ];
    (* file: "Aeneas/Std/SlicePattern.lean", line: 8 *)
    mk_trait_decl "core::slice::SlicePattern" "core.slice.SlicePattern"
      ~methods:[ ("as_slice", "as_slice") ];
    (* file: "Aeneas/Std/Slice.lean", line: 346 *)
    mk_trait_decl "core::slice::index::SliceIndex" "core.slice.index.SliceIndex"
      ~methods:
        [
          ("get", "get");
          ("get_mut", "get_mut");
          ("get_unchecked", "get_unchecked");
          ("get_unchecked_mut", "get_unchecked_mut");
          ("index", "index");
          ("index_mut", "index_mut");
        ];
    (* file: "Aeneas/Std/StringPattern.lean", line: 11 *)
    mk_trait_decl "core::str::pattern::Pattern" "core.str.pattern.Pattern"
      ~methods:[ ("literals", "literals") ];
    (* file: "Aeneas/Std/DecimalParse.lean", line: 9 *)
    mk_trait_decl "core::str::traits::FromStr" "core.str.traits.FromStr"
      ~methods:[ ("from_str", "from_str") ];
  ]

let lean_builtin_trait_impls =
  [
    (* file: "Aeneas/Std/Cow.lean", line: 19 *)
    mk_trait_impl "alloc::borrow::ToOwned<str, alloc::string::String>"
      "Str.Insts.AllocBorrowToOwnedString";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 21 *)
    mk_trait_impl "core::alloc::AllocatorClone<alloc::alloc::Global>"
      "core.alloc.AllocatorCloneGlobal";
    (* file: "Aeneas/Std/Core/Borrow.lean", line: 27 *)
    mk_trait_impl "core::borrow::Borrow<@T, @T>" "core.borrow.Borrow.Blanket";
    (* file: "Aeneas/Std/StringBorrow.lean", line: 17 *)
    mk_trait_impl "core::borrow::Borrow<alloc::string::String, str>"
      "alloc.string.String.Insts.CoreBorrowBorrowStr";
    (* file: "Aeneas/Std/Core/Core.lean", line: 127 *)
    mk_trait_impl "core::clone::Clone<()>" "core.clone.CloneUnit";
    (* file: "Aeneas/Std/Core/Core.lean", line: 138 *)
    mk_trait_impl "core::clone::Clone<(@A)>" "core.clone.CloneTuple1";
    (* file: "Aeneas/Std/Core/Core.lean", line: 156 *)
    mk_trait_impl "core::clone::Clone<(@A, @B)>" "core.clone.CloneTuple2";
    (* file: "Aeneas/Std/Core/Core.lean", line: 177 *)
    mk_trait_impl "core::clone::Clone<(@A, @B, @C)>" "core.clone.CloneTuple3";
    (* file: "Aeneas/Std/Core/Core.lean", line: 202 *)
    mk_trait_impl "core::clone::Clone<(@A, @B, @C, @D)>"
      "core.clone.CloneTuple4";
    (* file: "Aeneas/Std/Core/Core.lean", line: 230 *)
    mk_trait_impl "core::clone::Clone<(@A, @B, @C, @D, @E)>"
      "core.clone.CloneTuple5";
    (* file: "Aeneas/Std/Core/Core.lean", line: 261 *)
    mk_trait_impl "core::clone::Clone<(@A, @B, @C, @D, @E, @F)>"
      "core.clone.CloneTuple6";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 48 *)
    mk_trait_impl "core::clone::Clone<Box<@T>>" "core.clone.CloneBox"
      ~keep_params:(Some [ true; false ])
      ~keep_trait_clauses:(Some [ true; false ]);
    (* file: "Aeneas/Std/Array/Array.lean", line: 379 *)
    mk_trait_impl "core::clone::Clone<[@T; @N]>" "core.clone.CloneArray";
    (* file: "Aeneas/Std/Alloc/Alloc.lean", line: 18 *)
    mk_trait_impl "core::clone::Clone<alloc::alloc::Global>"
      "core.clone.CloneGlobal";
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 19 *)
    mk_trait_impl "core::clone::Clone<alloc::string::String>"
      "alloc.string.String.Insts.CoreCloneClone";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 641 *)
    mk_trait_impl "core::clone::Clone<alloc::vec::Vec<@T>>"
      "core.clone.CloneallocvecVec"
      ~keep_params:(Some [ true; false ])
      ~keep_trait_clauses:(Some [ true; false ]);
    (* file: "Aeneas/Std/Core/Core.lean", line: 36 *)
    mk_trait_impl "core::clone::Clone<bool>" "core.clone.CloneBool";
    (* file: "Aeneas/Std/IteratorClone.lean", line: 31 *)
    mk_trait_impl "core::clone::Clone<core::iter::adapters::map::Map<@I, @F>>"
      "core.clone.CloneMap";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 42 *)
    mk_trait_impl "core::clone::Clone<core::iter::sources::empty::Empty<@T>>"
      "core.clone.CloneEmpty";
    (* file: "Aeneas/Std/RangeClone.lean", line: 19 *)
    mk_trait_impl "core::clone::Clone<core::ops::range::Range<@Idx>>"
      "core.clone.CloneRange";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 48 *)
    mk_trait_impl "core::clone::Clone<core::option::Option<@T>>"
      "core.clone.CloneOption";
    (* file: "Aeneas/Std/IteratorClone.lean", line: 16 *)
    mk_trait_impl "core::clone::Clone<core::slice::iter::Iter<'0, @T>>"
      "core.clone.CloneSliceIter";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 255 *)
    mk_trait_impl "core::cmp::PartialEq<&'a @A, &'b @B>"
      "core.cmp.PartialEqShared";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 223 *)
    mk_trait_impl "core::cmp::PartialEq<(), ()>" "core.cmp.PartialEqUnit";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 59 *)
    mk_trait_impl "core::cmp::PartialEq<Box<@T>, Box<@T>>"
      "core.cmp.PartialEqBox"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Cow.lean", line: 86 *)
    mk_trait_impl
      "core::cmp::PartialEq<alloc::string::String, alloc::string::String>"
      "alloc.string.String.Insts.CoreCmpPartialEqString";
    (* file: "Aeneas/Std/Cow.lean", line: 113 *)
    mk_trait_impl "core::cmp::PartialEq<alloc::string::String, str>"
      "alloc.string.String.Insts.CoreCmpPartialEqStr";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 669 *)
    mk_trait_impl
      "core::cmp::PartialEq<alloc::vec::Vec<@T>, alloc::vec::Vec<@U>>"
      "core.cmp.PartialEqVec"
      ~keep_params:(Some [ true; true; false; false ]);
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 240 *)
    mk_trait_impl "core::cmp::PartialEq<bool, bool>" "core.cmp.PartialEqBool";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 48 *)
    mk_trait_impl
      "core::cmp::PartialEq<core::option::Option<@T>, core::option::Option<@T>>"
      "core.cmp.PartialEqOption";
    (* file: "Aeneas/Std/String.lean", line: 49 *)
    mk_trait_impl "core::cmp::PartialEq<str, str>" "core.cmp.PartialEqStr";
    (* file: "Aeneas/Std/Core/Cmp.lean", line: 287 *)
    mk_trait_impl "core::cmp::PartialOrd<&'a @A, &'b @B>"
      "core.cmp.PartialOrdShared";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 215 *)
    mk_trait_impl
      "core::cmp::PartialOrd<core::option::Option<@T>, \
       core::option::Option<@T>>"
      "core.cmp.PartialOrdOption";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 38 *)
    mk_trait_impl "core::convert::AsMut<Box<@T>, @T>" "core.convert.AsMutBox";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 486 *)
    mk_trait_impl "core::convert::AsMut<[@T; @N], [@T]>"
      "Array.Insts.CoreConvertAsMutSlice";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 235 *)
    mk_trait_impl "core::convert::AsRef<&'0 @T, @U>" "core.convert.AsRefShared";
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 70 *)
    mk_trait_impl "core::convert::AsRef<Box<@T>, @T>" "core.convert.AsRefBox"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 480 *)
    mk_trait_impl "core::convert::AsRef<[@T; @N], [@T]>"
      "Array.Insts.CoreConvertAsRefSlice";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 217 *)
    mk_trait_impl "core::convert::AsRef<[@T], [@T]>" "core.convert.AsRefSlice";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 201 *)
    mk_trait_impl "core::convert::AsRef<alloc::vec::Vec<@T>, [@T]>"
      "core.convert.AsRefVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/ChoiceAdapters.lean", line: 63 *)
    mk_trait_impl "core::convert::AsRef<str, str>" "core.convert.AsRefStr";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 34 *)
    mk_trait_impl "core::convert::From<@Self, @Self>" "core.convert.FromSame";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 557 *)
    mk_trait_impl "core::convert::From<Box<[@T]>, alloc::vec::Vec<@T>>"
      "core.convert.FromBoxSliceVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Cow.lean", line: 138 *)
    mk_trait_impl
      "core::convert::From<alloc::borrow::Cow<'a, str, alloc::string::String>, \
       &'a str>"
      "alloc.borrow.CowStr.FromStr";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 541 *)
    mk_trait_impl "core::convert::From<alloc::vec::Vec<@T>, [@T; @N]>"
      "core.convert.FromVecArray";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 22 *)
    mk_trait_impl "core::convert::From<i128, u32>"
      "core.convert.num.FromI128U32";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 38 *)
    mk_trait_impl "core::convert::From<i128, u64>"
      "core.convert.num.FromI128U64";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 193 *)
    mk_trait_impl "core::convert::From<i64, u32>" "core.convert.num.FromI64U32";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 21 *)
    mk_trait_impl "core::convert::Into<@Self, @T>" "core.convert.IntoFrom";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 323 *)
    mk_trait_impl
      "core::convert::TryFrom<&'a [@T; @N], &'a [@T], \
       core::array::TryFromSliceError>"
      "core.convert.TryFromSharedArraySliceTryFromSliceError";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 78 *)
    mk_trait_impl
      "core::convert::TryFrom<i32, i128, core::num::error::TryFromIntError>"
      "core.convert.num.TryFromI32I128";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 105 *)
    mk_trait_impl
      "core::convert::TryFrom<i64, u64, core::num::error::TryFromIntError>"
      "core.convert.num.TryFromI64U64";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 146 *)
    mk_trait_impl
      "core::convert::TryFrom<u16, u32, core::num::error::TryFromIntError>"
      "core.convert.num.TryFromU16U32";
    (* file: "Aeneas/Std/Scalar/WideConvert.lean", line: 51 *)
    mk_trait_impl
      "core::convert::TryFrom<u64, i128, core::num::error::TryFromIntError>"
      "core.convert.num.TryFromU64I128";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 64 *)
    mk_trait_impl "core::convert::TryInto<@T, @U, @E>"
      "core.convert.TryInto.Blanket";
    (* file: "Aeneas/Std/Core/Convert.lean", line: 58 *)
    mk_trait_impl "core::convert::{core::convert::TryInto<@T, @U>}"
      "core.convert.TryIntoFrom";
    (* file: "Aeneas/Std/BorrowedElements.lean", line: 90 *)
    mk_trait_impl "core::default::Default<&'0 mut [@T]>"
      "MutSlice.Insts.CoreDefaultDefault";
    (* file: "Aeneas/Std/BorrowFilter.lean", line: 40 *)
    mk_trait_impl "core::default::Default<Box<[@T]>>"
      "alloc.boxed.DefaultBoxSlice";
    (* file: "Aeneas/Std/Array/Array.lean", line: 472 *)
    mk_trait_impl "core::default::Default<[@T; 0]>"
      "core.default.DefaultArrayEmpty";
    (* file: "Aeneas/Std/Array/Array.lean", line: 461 *)
    mk_trait_impl "core::default::Default<[@T; @N]>" "core.default.DefaultArray";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 49 *)
    mk_trait_impl
      "core::default::Default<alloc::collections::btree::map::BTreeMap<@K, @V, \
       alloc::alloc::Global>>"
      "alloc.collections.btree.map.BTreeMap.instDefault";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 172 *)
    mk_trait_impl "core::fmt::Debug<&'0 @T>" "core.fmt.DebugShared";
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 178 *)
    mk_trait_impl "core::fmt::Debug<()>" "core.fmt.DebugUnit";
    (* file: "Aeneas/Std/Array/ArrayDebug.lean", line: 18 *)
    mk_trait_impl "core::fmt::Debug<[@T; @N]>" "Array.Insts.CoreFmtDebug";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 690 *)
    mk_trait_impl "core::fmt::Debug<alloc::vec::Vec<@T>>" "core.fmt.DebugVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Core/Fmt.lean", line: 183 *)
    mk_trait_impl "core::fmt::Debug<bool>" "core.fmt.DebugBool";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 289 *)
    mk_trait_impl "core::fmt::Debug<core::array::TryFromSliceError>"
      "core.fmt.DebugTryFromSliceError";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 661 *)
    mk_trait_impl "core::fmt::Debug<core::num::error::TryFromIntError>"
      "core.fmt.DebugTryFromIntError";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 136 *)
    mk_trait_impl "core::fmt::Debug<i128>" "core.fmt.DebugI128";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 121 *)
    mk_trait_impl "core::fmt::Debug<i16>" "core.fmt.DebugI16";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 126 *)
    mk_trait_impl "core::fmt::Debug<i32>" "core.fmt.DebugI32";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 131 *)
    mk_trait_impl "core::fmt::Debug<i64>" "core.fmt.DebugI64";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 116 *)
    mk_trait_impl "core::fmt::Debug<i8>" "core.fmt.DebugI8";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 141 *)
    mk_trait_impl "core::fmt::Debug<isize>" "core.fmt.DebugIsize";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 70 *)
    mk_trait_impl "core::fmt::Debug<u128>" "core.fmt.DebugU128";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 55 *)
    mk_trait_impl "core::fmt::Debug<u16>" "core.fmt.DebugU16";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 60 *)
    mk_trait_impl "core::fmt::Debug<u32>" "core.fmt.DebugU32";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 65 *)
    mk_trait_impl "core::fmt::Debug<u64>" "core.fmt.DebugU64";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 50 *)
    mk_trait_impl "core::fmt::Debug<u8>" "core.fmt.DebugU8";
    (* file: "Aeneas/Std/Scalar/Fmt.lean", line: 75 *)
    mk_trait_impl "core::fmt::Debug<usize>" "core.fmt.DebugUsize";
    (* file: "Aeneas/Std/Cow.lean", line: 193 *)
    mk_trait_impl "core::fmt::Display<&'0 @T>" "core.fmt.DisplayShared";
    (* file: "Aeneas/Std/Cow.lean", line: 207 *)
    mk_trait_impl "core::fmt::Display<alloc::borrow::Cow<'0, @B, @O>>"
      "alloc.borrow.Cow.Insts.CoreFmtDisplay";
    (* file: "Aeneas/Std/Cow.lean", line: 183 *)
    mk_trait_impl "core::fmt::Display<alloc::string::String>"
      "alloc.string.String.Insts.CoreFmtDisplay";
    (* file: "Aeneas/Std/Cow.lean", line: 175 *)
    mk_trait_impl "core::fmt::Display<str>" "Str.Insts.CoreFmtDisplay";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 246 *)
    mk_trait_impl "core::fmt::LowerHex<u64>" "core.fmt.LowerHexU64";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 548 *)
    mk_trait_impl "core::iter::range::Step<i128>" "core.iter.range.StepI128";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 509 *)
    mk_trait_impl "core::iter::range::Step<i16>" "core.iter.range.StepI16";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 522 *)
    mk_trait_impl "core::iter::range::Step<i32>" "core.iter.range.StepI32";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 535 *)
    mk_trait_impl "core::iter::range::Step<i64>" "core.iter.range.StepI64";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 496 *)
    mk_trait_impl "core::iter::range::Step<i8>" "core.iter.range.StepI8";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 483 *)
    mk_trait_impl "core::iter::range::Step<isize>" "core.iter.range.StepIsize";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 470 *)
    mk_trait_impl "core::iter::range::Step<u128>" "core.iter.range.StepU128";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 431 *)
    mk_trait_impl "core::iter::range::Step<u16>" "core.iter.range.StepU16";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 444 *)
    mk_trait_impl "core::iter::range::Step<u32>" "core.iter.range.StepU32";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 457 *)
    mk_trait_impl "core::iter::range::Step<u64>" "core.iter.range.StepU64";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 418 *)
    mk_trait_impl "core::iter::range::Step<u8>" "core.iter.range.StepU8";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 405 *)
    mk_trait_impl "core::iter::range::Step<usize>" "core.iter.range.StepUsize";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 85 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i128, &'a i128>"
      "core.iter.traits.accum.checked.SumSharedI128";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 85 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i128, i128>"
      "core.iter.traits.accum.checked.SumI128";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 82 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i16, &'a i16>"
      "core.iter.traits.accum.checked.SumSharedI16";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 82 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i16, i16>"
      "core.iter.traits.accum.checked.SumI16";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 83 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i32, &'a i32>"
      "core.iter.traits.accum.checked.SumSharedI32";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 83 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i32, i32>"
      "core.iter.traits.accum.checked.SumI32";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 84 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i64, &'a i64>"
      "core.iter.traits.accum.checked.SumSharedI64";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 84 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i64, i64>"
      "core.iter.traits.accum.checked.SumI64";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 81 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i8, &'a i8>"
      "core.iter.traits.accum.checked.SumSharedI8";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 81 *)
    mk_trait_impl "core::iter::traits::accum::Sum<i8, i8>"
      "core.iter.traits.accum.checked.SumI8";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 86 *)
    mk_trait_impl "core::iter::traits::accum::Sum<isize, &'a isize>"
      "core.iter.traits.accum.checked.SumSharedIsize";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 86 *)
    mk_trait_impl "core::iter::traits::accum::Sum<isize, isize>"
      "core.iter.traits.accum.checked.SumIsize";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 79 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u128, &'a u128>"
      "core.iter.traits.accum.checked.SumSharedU128";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 79 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u128, u128>"
      "core.iter.traits.accum.checked.SumU128";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 76 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u16, &'a u16>"
      "core.iter.traits.accum.checked.SumSharedU16";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 76 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u16, u16>"
      "core.iter.traits.accum.checked.SumU16";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 77 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u32, &'a u32>"
      "core.iter.traits.accum.checked.SumSharedU32";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 77 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u32, u32>"
      "core.iter.traits.accum.checked.SumU32";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 78 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u64, &'a u64>"
      "core.iter.traits.accum.checked.SumSharedU64";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 78 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u64, u64>"
      "core.iter.traits.accum.checked.SumU64";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 75 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u8, &'a u8>"
      "core.iter.traits.accum.checked.SumSharedU8";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 75 *)
    mk_trait_impl "core::iter::traits::accum::Sum<u8, u8>"
      "core.iter.traits.accum.checked.SumU8";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 80 *)
    mk_trait_impl "core::iter::traits::accum::Sum<usize, &'a usize>"
      "core.iter.traits.accum.checked.SumSharedUsize";
    (* file: "Aeneas/Std/IteratorSum.lean", line: 80 *)
    mk_trait_impl "core::iter::traits::accum::Sum<usize, usize>"
      "core.iter.traits.accum.checked.SumUsize";
    (* file: "Aeneas/Std/IteratorPartition.lean", line: 114 *)
    mk_trait_impl
      "core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, &'a @T>"
      "core.iter.traits.collect.ExtendSharedVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/IteratorPartition.lean", line: 109 *)
    mk_trait_impl "core::iter::traits::collect::Extend<alloc::vec::Vec<@T>, @T>"
      "core.iter.traits.collect.ExtendVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 83 *)
    mk_trait_impl
      "core::iter::traits::collect::FromIterator<alloc::vec::Vec<@T>, @T>"
      "core.iter.traits.collect.FromIteratorVec";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 269 *)
    mk_trait_impl
      "core::iter::traits::collect::FromIterator<core::option::Option<@V>, \
       core::option::Option<@T>>"
      "core.iter.traits.collect.FromIteratorOptionVec";
    (* file: "Aeneas/Std/SliceIter.lean", line: 159 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<&'a [@T; @N], &'a @T, \
       core::slice::iter::Iter<'a, @T>>"
      "SharedArray.Insts.CoreIterTraitsCollectIntoIteratorSharedIter";
    (* file: "Aeneas/Std/SliceIter.lean", line: 201 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<&'a [@T], &'a @T, \
       core::slice::iter::Iter<'a, @T>>"
      "SharedSlice.Insts.CoreIterTraitsCollectIntoIteratorSharedIter";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 478 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<&'a alloc::vec::Vec<@T>, &'a \
       @T, core::slice::iter::Iter<'a, @T>>"
      "core.iter.traits.collect.IntoIteratorSharedVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Core/Iter.lean", line: 212 *)
    mk_trait_impl "core::iter::traits::collect::IntoIterator<@I, @Item, @I>"
      "core.iter.traits.collect.IntoIterator.Blanket";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 601 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<[@T; @N], @T, \
       core::array::iter::IntoIter<@T, @N>>"
      "core.iter.traits.collect.IntoIteratorArray";
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 50 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<alloc::vec::Vec<@T>, @T, \
       alloc::vec::into_iter::IntoIter<@T, @A>>"
      "core.iter.traits.collect.IntoIteratorVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 31 *)
    mk_trait_impl
      "core::iter::traits::collect::IntoIterator<core::option::Option<@T>, @T, \
       core::option::IntoIter<@T>>"
      "core.iter.traits.collect.IntoIteratorOption";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 213 *)
    mk_trait_impl
      "core::iter::traits::double_ended::DoubleEndedIterator<alloc::collections::btree::map::Range<'a, \
       @K, @V>, (&'a @K, &'a @V)>"
      "alloc.collections.btree.map.Range.doubleEnded";
    (* file: "Aeneas/Std/RangeIter.lean", line: 555 *)
    mk_trait_impl
      "core::iter::traits::double_ended::DoubleEndedIterator<core::ops::range::Range<@A>, \
       @A>"
      "core.ops.range.Range.Insts.DoubleEndedIterator";
    (* file: "Aeneas/Std/BTreeMap.lean", line: 207 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<alloc::collections::btree::map::Range<'a, \
       @K, @V>, (&'a @K, &'a @V)>"
      "alloc.collections.btree.map.Range.iterator";
    (* file: "Aeneas/Std/Alloc/Vec/IntoIter.lean", line: 30 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<alloc::vec::into_iter::IntoIter<@T, \
       @A>, @T>"
      "core.iter.traits.iterator.IteratorVecIntoIter"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 594 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::array::iter::IntoIter<@T, \
       @N>, @T>"
      "core.iter.traits.iterator.IteratorIntoIterArray";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 414 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::chain::Chain<@A, \
       @B>, @Clause0_Item>"
      "core.iter.traits.iterator.IteratorChain";
    (* file: "Aeneas/Std/IteratorCopied.lean", line: 36 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::copied::Copied<@I>, \
       @T>"
      "core.iter.traits.iterator.IteratorCopied";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 578 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::enumerate::Enumerate<@I>, \
       (usize, @Clause0_Item)>"
      "core.iter.traits.iterator.IteratorEnumerate";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 462 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::filter::Filter<@I, \
       @P>, @Clause0_Item>"
      "core.iter.traits.iterator.IteratorFilter";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 191 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::filter_map::FilterMap<@I, \
       @F>, @B>"
      "core.iter.traits.iterator.IteratorFilterMap";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 774 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::FlatMap<@I, \
       @U, @F, @B, @J>, @B>"
      "core.iter.traits.iterator.IteratorFlatMap";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 68 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::flatten::Flatten<@I, \
       @A, @B, @J>, @B>"
      "core.iter.traits.iterator.IteratorFlatten";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 237 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::map::Map<@I, \
       @F>, @B>"
      "core.iter.traits.iterator.IteratorMap";
    (* file: "Aeneas/Std/IteratorPeekable.lean", line: 78 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::peekable::Peekable<@I, \
       @Clause0_Item>, @Clause0_Item>"
      "core.iter.traits.iterator.IteratorPeekable";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 498 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::rev::Rev<@I>, \
       @Clause0_Clause0_Item>"
      "core.iter.traits.iterator.IteratorRev";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 169 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::step_by::StepBy<@I>, \
       @Clause0_Item>"
      "core.iter.traits.iterator.IteratorStepBy";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 645 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::take::Take<@I>, \
       @Clause0_Item>"
      "core.iter.traits.iterator.IteratorTake";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 520 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::adapters::take_while::TakeWhile<@I, \
       @P>, @Clause0_Item>"
      "core.iter.traits.iterator.IteratorTakeWhile";
    (* file: "Aeneas/Std/IteratorEmpty.lean", line: 29 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::sources::empty::Empty<@T>, \
       @T>"
      "core.iter.traits.iterator.IteratorEmpty";
    (* file: "Aeneas/Std/IteratorAdapters.lean", line: 352 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::iter::sources::once::Once<@T>, \
       @T>"
      "core.iter.traits.iterator.IteratorOnce";
    (* file: "Aeneas/Std/Core/Iter.lean", line: 696 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::ops::range::Range<@A>, @A>"
      "core.iter.traits.iterator.IteratorRange";
    (* file: "Aeneas/Std/RangeIter.lean", line: 566 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::ops::range::RangeInclusive<@A>, \
       @A>"
      "core.ops.range.RangeInclusive.Insts.CoreIterTraitsIteratorIterator";
    (* file: "Aeneas/Std/IteratorFlatten.lean", line: 20 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::option::IntoIter<@A>, @A>"
      "core.iter.traits.iterator.IteratorIntoIterOption";
    (* file: "Aeneas/Std/SliceChunks.lean", line: 56 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::Chunks<'a, \
       @T>, &'a [@T]>"
      "core.iter.traits.iterator.IteratorChunks";
    (* file: "Aeneas/Std/SliceIter.lean", line: 241 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExact<'a, \
       @T>, &'a [@T]>"
      "core.iter.traits.iterator.IteratorChunksExact";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 87 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::ChunksExactMut<'a, \
       @T>, &'a mut [@T]>"
      "core.iter.traits.iterator.IteratorChunksExactMut";
    (* file: "Aeneas/Std/SliceChunksMut.lean", line: 81 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::ChunksMut<'a, \
       @T>, &'a mut [@T]>"
      "core.iter.traits.iterator.IteratorChunksMut";
    (* file: "Aeneas/Std/SliceIter.lean", line: 132 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::Iter<'a, @T>, \
       &'a @T>"
      "core.iter.traits.iterator.IteratorSliceIter";
    (* file: "Aeneas/Std/MutAdapters.lean", line: 47 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::IterMut<'a, \
       @T>, &'a mut @T>"
      "core.iter.traits.iterator.IteratorSliceIterMut";
    (* file: "Aeneas/Std/SliceWindows.lean", line: 45 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::slice::iter::Windows<'a, \
       @T>, &'a [@T]>"
      "core.iter.traits.iterator.IteratorWindows";
    (* file: "Aeneas/Std/StringIter.lean", line: 115 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::str::iter::Bytes<'a>, u8>"
      "core.str.iter.IteratorBytes";
    (* file: "Aeneas/Std/StringIter.lean", line: 24 *)
    mk_trait_impl
      "core::iter::traits::iterator::Iterator<core::str::iter::Chars<'a>, char>"
      "core.iter.traits.iterator.IteratorChars";
    (* file: "Aeneas/Std/Array/Array.lean", line: 477 *)
    mk_trait_impl "core::marker::Copy<[@T; @N]>" "Array.Insts.CoreMarkerCopy";
    (* file: "Aeneas/Std/Core/Core.lean", line: 46 *)
    mk_trait_impl "core::marker::Copy<bool>" "core.marker.CopyBool";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 263 *)
    mk_trait_impl "core::ops::bit::BitAnd<&'0 u32, u32, u32>"
      "core.ops.bit.BitAndSharedU32";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 250 *)
    mk_trait_impl "core::ops::bit::BitAnd<&'0 u8, u8, u8>"
      "core.ops.bit.BitAndSharedU8";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 20 *)
    mk_trait_impl "core::ops::deref::Deref<Box<@T>, @T>"
      "core.ops.deref.DerefBoxInst"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Cow.lean", line: 35 *)
    mk_trait_impl "core::ops::deref::Deref<alloc::borrow::Cow<'0, @B, @O>, @B>"
      "alloc.borrow.Cow.Deref";
    (* file: "Aeneas/Std/OwnedAdapters.lean", line: 35 *)
    mk_trait_impl "core::ops::deref::Deref<alloc::string::String, str>"
      "alloc.string.String.Insts.CoreOpsDerefDerefStr";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 458 *)
    mk_trait_impl "core::ops::deref::Deref<alloc::vec::Vec<@T>, [@T]>"
      "core.ops.deref.DerefVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/LazyCell.lean", line: 35 *)
    mk_trait_impl
      "core::ops::deref::Deref<core::cell::lazy::LazyCell<@T, @F>, @T>"
      "core.cell.lazy.LazyCell.Insts.CoreOpsDerefDeref";
    (* file: "Aeneas/Std/Alloc/Boxed.lean", line: 27 *)
    mk_trait_impl "core::ops::deref::DerefMut<Box<@T>, @T>"
      "core.ops.deref.DerefMutBoxInst"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 469 *)
    mk_trait_impl "core::ops::deref::DerefMut<alloc::vec::Vec<@T>, [@T]>"
      "core.ops.deref.DerefMutVec"
      ~keep_params:(Some [ true; false ]);
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 128 *)
    mk_trait_impl "core::ops::function::Fn<&'a @F, @A, @O>"
      "core.ops.function.FnShared";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 116 *)
    mk_trait_impl "core::ops::function::FnMut<&'a @F, @A, @O>"
      "core.ops.function.FnMutShared";
    (* file: "Aeneas/Std/Core/Adapters.lean", line: 104 *)
    mk_trait_impl "core::ops::function::FnOnce<&'a @F, @A, @O>"
      "core.ops.function.FnOnceShared";
    (* file: "Aeneas/Std/SliceAdapters.lean", line: 395 *)
    mk_trait_impl
      "core::ops::function::FnOnce<@,\
      \ (&'0 mut [@T]), core::option::Option<&'0 mut [@T; @N]>>"
      "core.ops.function.LendingSlice";
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 111 *)
    mk_trait_impl "core::ops::index::Index<[@T; @N], @I, @O>"
      "core.ops.index.IndexArray";
    (* file: "Aeneas/Std/Slice.lean", line: 569 *)
    mk_trait_impl "core::ops::index::Index<[@T], @I, @O>"
      "core.ops.index.IndexSlice";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 279 *)
    mk_trait_impl "core::ops::index::Index<alloc::vec::Vec<@T>, @I, @O>"
      "alloc.vec.Vec.Index"
      ~keep_params:(Some [ true; true; false; true ]);
    (* file: "Aeneas/Std/Array/ArraySlice.lean", line: 118 *)
    mk_trait_impl "core::ops::index::IndexMut<[@T; @N], @I, @O>"
      "core.ops.index.IndexMutArray";
    (* file: "Aeneas/Std/Slice.lean", line: 576 *)
    mk_trait_impl "core::ops::index::IndexMut<[@T], @I, @O>"
      "core.ops.index.IndexMutSlice";
    (* file: "Aeneas/Std/Alloc/Vec.lean", line: 287 *)
    mk_trait_impl "core::ops::index::IndexMut<alloc::vec::Vec<@T>, @I, @O>"
      "alloc.vec.Vec.IndexMut"
      ~keep_params:(Some [ true; true; false; true ]);
    (* file: "Aeneas/Std/RangeBounds.lean", line: 126 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<(core::ops::range::Bound<@T>, \
       core::ops::range::Bound<@T>), @T>"
      "core.ops.range.BoundsPair";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 79 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::Range<@T>, @T>"
      "core.ops.range.BoundsRange";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 34 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::RangeFrom<@T>, @T>"
      "core.ops.range.BoundsRangeFrom";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 111 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::RangeFull, @T>"
      "core.ops.range.BoundsRangeFull";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 96 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::RangeInclusive<@T>, @T>"
      "core.ops.range.BoundsRangeInclusive";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 49 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::RangeTo<@T>, @T>"
      "core.ops.range.BoundsRangeTo";
    (* file: "Aeneas/Std/RangeBounds.lean", line: 64 *)
    mk_trait_impl
      "core::ops::range::RangeBounds<core::ops::range::RangeToInclusive<@T>, \
       @T>"
      "core.ops.range.BoundsRangeToInclusive";
    (* file: "Aeneas/Std/Core/Try.lean", line: 31 *)
    mk_trait_impl
      "core::ops::try_trait::FromResidual<core::option::Option<@T>, \
       core::option::Option<!>>"
      "core.ops.try_trait.FromResidualOption";
    (* file: "Aeneas/Std/Core/Try.lean", line: 45 *)
    mk_trait_impl
      "core::ops::try_trait::FromResidual<core::result::Result<@T, @F>, \
       core::result::Result<!, @E>>"
      "core.ops.try_trait.FromResidualResult";
    (* file: "Aeneas/Std/Core/Try.lean", line: 37 *)
    mk_trait_impl
      "core::ops::try_trait::Try<core::option::Option<@T>, @T, \
       core::option::Option<!>>"
      "core.ops.try_trait.TryOption";
    (* file: "Aeneas/Std/Core/Try.lean", line: 51 *)
    mk_trait_impl
      "core::ops::try_trait::Try<core::result::Result<@T, @E>, @T, \
       core::result::Result<!, @E>>"
      "core.ops.try_trait.TryResult";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 25 *)
    mk_trait_impl "core::slice::SlicePattern<[@T; @N], @T>"
      "Array.Insts.CoreSliceSlicePattern";
    (* file: "Aeneas/Std/SlicePattern.lean", line: 16 *)
    mk_trait_impl "core::slice::SlicePattern<[@T], @T>"
      "Slice.Insts.CoreSliceSlicePattern";
    (* file: "Aeneas/Std/Slice.lean", line: 442 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::Range<usize>, [@T], \
       [@T]>"
      "core.slice.index.SliceIndexRangeUsizeSlice";
    (* file: "Aeneas/Std/Slice.lean", line: 704 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, \
       [@T], [@T]>"
      "core.slice.index.SliceIndexRangeFromUsizeSlice";
    (* file: "Aeneas/Std/StringRange.lean", line: 48 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::RangeFrom<usize>, str, \
       str>"
      "core.str.traits.SliceIndexRangeFromUsizeStr";
    (* file: "Aeneas/Std/Slice.lean", line: 558 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::RangeFull, [@T], [@T]>"
      "core.slice.index.SliceIndexRangeFullSlice";
    (* file: "Aeneas/Std/Slice.lean", line: 508 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, [@T], \
       [@T]>"
      "core.slice.index.SliceIndexRangeToUsizeSlice";
    (* file: "Aeneas/Std/StringRange.lean", line: 42 *)
    mk_trait_impl
      "core::slice::index::SliceIndex<core::ops::range::RangeTo<usize>, str, \
       str>"
      "core.str.traits.SliceIndexRangeToUsizeStr";
    (* file: "Aeneas/Std/Slice.lean", line: 615 *)
    mk_trait_impl "core::slice::index::SliceIndex<usize, [@T], @T>"
      "core.slice.index.SliceIndexUsizeSlice";
    (* file: "Aeneas/Std/StringPattern.lean", line: 33 *)
    mk_trait_impl "core::str::pattern::Pattern<&'b [char; @N]>"
      "core.str.pattern.PatternRefArrayChar";
    (* file: "Aeneas/Std/StringPattern.lean", line: 36 *)
    mk_trait_impl "core::str::pattern::Pattern<&'b [char]>"
      "core.str.pattern.PatternSliceChar";
    (* file: "Aeneas/Std/StringPattern.lean", line: 26 *)
    mk_trait_impl "core::str::pattern::Pattern<&'b str>"
      "core.str.pattern.PatternStr";
    (* file: "Aeneas/Std/StringPattern.lean", line: 29 *)
    mk_trait_impl "core::str::pattern::Pattern<[char; @N]>"
      "core.str.pattern.PatternArrayChar";
    (* file: "Aeneas/Std/StringPattern.lean", line: 23 *)
    mk_trait_impl "core::str::pattern::Pattern<char>"
      "core.str.pattern.PatternChar";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 107 *)
    mk_trait_impl
      "core::str::traits::FromStr<i128, core::num::error::ParseIntError>"
      "core.num.FromStrI128";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 86 *)
    mk_trait_impl
      "core::str::traits::FromStr<i16, core::num::error::ParseIntError>"
      "core.num.FromStrI16";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 93 *)
    mk_trait_impl
      "core::str::traits::FromStr<i32, core::num::error::ParseIntError>"
      "core.num.FromStrI32";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 100 *)
    mk_trait_impl
      "core::str::traits::FromStr<i64, core::num::error::ParseIntError>"
      "core.num.FromStrI64";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 79 *)
    mk_trait_impl
      "core::str::traits::FromStr<i8, core::num::error::ParseIntError>"
      "core.num.FromStrI8";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 114 *)
    mk_trait_impl
      "core::str::traits::FromStr<isize, core::num::error::ParseIntError>"
      "core.num.FromStrIsize";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 149 *)
    mk_trait_impl
      "core::str::traits::FromStr<u128, core::num::error::ParseIntError>"
      "core.num.FromStrU128";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 128 *)
    mk_trait_impl
      "core::str::traits::FromStr<u16, core::num::error::ParseIntError>"
      "core.num.FromStrU16";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 135 *)
    mk_trait_impl
      "core::str::traits::FromStr<u32, core::num::error::ParseIntError>"
      "core.num.FromStrU32";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 142 *)
    mk_trait_impl
      "core::str::traits::FromStr<u64, core::num::error::ParseIntError>"
      "core.num.FromStrU64";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 121 *)
    mk_trait_impl
      "core::str::traits::FromStr<u8, core::num::error::ParseIntError>"
      "core.num.FromStrU8";
    (* file: "Aeneas/Std/DecimalParse.lean", line: 156 *)
    mk_trait_impl
      "core::str::traits::FromStr<usize, core::num::error::ParseIntError>"
      "core.num.FromStrUsize";
  ]
