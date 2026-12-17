pub mod fhash;
pub mod fscan;
pub mod offsets;

#[target_feature(enable = "fxsr,avx2,bmi1,bmi2,cmpxchg16b,f16c,fma,lzcnt,movbe,popcnt,xsave")]
pub fn nul_len_avx2(rest: &[u8]) -> usize {
    nul_len_simd(fearless_simd::x86::Avx2::assume_supported(), rest)
}

#[cfg(target_arch = "x86_64")]
#[target_feature(enable = "fxsr,sse,sse2")]
pub fn nul_len_sse2(rest: &[u8]) -> usize {
    nul_len_simd(fearless_simd::x86::Sse2::assume_supported(), rest)
}

#[cfg(target_arch = "x86_64")]
#[inline(always)]
fn nul_len_simd<S: fearless_simd::Simd>(simd: S, rest: &[u8]) -> usize {
    use fearless_simd::{SimdBase, SimdMask, u8x16};
    let width = S::u8s::LEN;
    let mut i = 0;
    while i + width <= rest.len() {
        let bytes = S::u8s::from_slice(simd, &rest[i..i + width]);
        let mask = bytes.simd_eq(0u8).to_bitmask();
        if mask != 0 {
            return i + mask.trailing_zeros() as usize;
        }
        i += width;
    }
    // AVX2 can leave one full SSE2 block before the scalar tail.
    if width == 32 && i + 16 <= rest.len() {
        let bytes = u8x16::from_slice(simd, &rest[i..i + 16]);
        let mask = bytes.simd_eq(0u8).to_bitmask();
        if mask != 0 {
            return i + mask.trailing_zeros() as usize;
        }
        i += 16;
    }
    while i < rest.len() {
        if rest[i] == 0 {
            return i;
        }
        i += 1;
    }
    rest.len()
}
