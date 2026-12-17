use fearless_simd::{Bytes, SimdBase, SimdMask, u8x16, u32x4, u64x2, x86::Sse2};

pub fn matches(s: Sse2, input: &[u8], x: u32, y: u64) -> u64 {
    let v = u8x16::from_slice(s, input);
    let a = u32x4::splat(s, x).to_bytes();
    let b = u64x2::splat(s, y).to_bytes();
    (v.simd_eq(a) | v.simd_eq(b) | v.simd_eq(0u8)).to_bitmask()
}
