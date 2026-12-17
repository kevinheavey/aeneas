use fearless_simd::{
    prelude::*,
    u8x16, u8x32,
    x86::{Avx2, Sse2},
};
#[inline(always)]
pub fn mask32(s: Avx2, a: &[u8; 32]) -> u32 {
    u8x32::from_slice(s, a).simd_eq(0u8).to_bitmask() as u32
}
#[inline(always)]
pub fn mask16(s: Sse2, a: &[u8; 16]) -> u32 {
    u8x16::from_slice(s, a).simd_eq(0u8).to_bitmask() as u32
}
