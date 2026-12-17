use fearless_simd::{prelude::*, u8x16, u32x8, x86::Avx2};
#[inline(always)]
pub fn block(s: Avx2, block: &[u8; 16], lo: &[u32; 8], hi: &[u32; 8]) -> u32 {
    let v = u8x16::from_slice(s, block);
    let upper = v.simd_gt(64u8) & v.simd_lt(91u8);
    let b = upper.select(v | 32u8, v);
    let (l, h) = b.widen();
    let (l0, l1) = l.widen();
    let (h0, h1) = h.widen();
    let a = l0.combine(l1) * u32x8::from_slice(s, lo);
    let b = h0.combine(h1) * u32x8::from_slice(s, hi);
    (a + b).reduce_sum()
}
