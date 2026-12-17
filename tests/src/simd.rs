//@ [!lean] skip
//@ [lean] subdir=Simd
//@ charon-args=--targets x86_64-unknown-linux-gnu
#![feature(register_tool)]
#![register_tool(verify)]
#![cfg(target_arch = "x86_64")]

use core::arch::x86_64::*;

/// Bit i reports whether byte i equals the needle.
pub fn byte_mask(bytes: __m128i, needle: i8) -> i32 {
    unsafe { _mm_movemask_epi8(_mm_cmpeq_epi8(bytes, _mm_set1_epi8(needle))) }
}

#[verify::test]
pub fn test_sse2() {
    unsafe {
        let bytes = _mm_set_epi32(-1, 0, 0, 0xff);
        assert!(byte_mask(bytes, -1) == 0xf001);
        assert!(_mm_movemask_epi8(_mm_cmpgt_epi8(bytes, _mm_setzero_si128())) == 0);

        // A carry from the low lane must not reach the next one.
        let x = _mm_setr_epi32(-1, 41, 2, 3);
        let y = _mm_add_epi32(x, _mm_set1_epi32(1));
        assert!(_mm_cvtsi128_si64(y) == 42 << 32);
        assert!(_mm_cvtsi128_si32(_mm_shuffle_epi32::<0x1b>(y)) == 4);

        let hi = _mm_unpackhi_epi64(_mm_setzero_si128(), x);
        assert!(_mm_cvtsi128_si32(_mm_srli_si128::<8>(hi)) == 2);
        assert!(_mm_movemask_epi8(_mm_slli_epi16::<16>(bytes)) == 0);

        let mask = _mm_andnot_si128(_mm_set1_epi8(0x7f), bytes);
        assert!(_mm_movemask_epi8(mask) == 0xf001);
    }
}

/// # Safety
/// The caller must have AVX2 support.
#[target_feature(enable = "avx2")]
pub unsafe fn byte_mask_wide(bytes: __m256i, needle: i8) -> i32 {
    _mm256_movemask_epi8(_mm256_cmpeq_epi8(bytes, _mm256_set1_epi8(needle)))
}

/// # Safety
/// The caller must have AVX2 support.
#[target_feature(enable = "avx2")]
#[verify::test]
pub unsafe fn test_avx2() {
    let bytes = _mm256_setr_epi32(1, 0, 0, 0, 2, 0, 0, -0x8000_0000);
    assert!(byte_mask_wide(bytes, -128) == -0x8000_0000);

    // Shifts and alignment never move a byte between the 128-bit halves.
    let shifted = _mm256_srli_si256::<15>(bytes);
    assert!(_mm256_movemask_epi8(shifted) == 0x0001_0000);
    let rotated = _mm256_alignr_epi8::<1>(bytes, bytes);
    assert!(_mm256_movemask_epi8(rotated) == 0x4000_0000);
    let mixed = _mm256_blend_epi16::<0x80>(bytes, _mm256_set1_epi16(-1));
    assert!(_mm256_movemask_epi8(mixed) as u32 == 0xc000_c000);

    // Each half selects its own first byte. Negative selectors produce zero.
    let control = _mm256_set1_epi32(0x0080_0080);
    let shuffled = _mm256_shuffle_epi8(bytes, control);
    let lo = _mm256_castsi256_si128(shuffled);
    let hi = _mm256_extracti128_si256::<1>(shuffled);
    assert!(_mm_cvtsi128_si32(lo) == 0x0100_0100);
    assert!(_mm_cvtsi128_si32(hi) == 0x0200_0200);
}

#[cfg(test)]
mod tests {
    #[test]
    fn sse2() {
        super::test_sse2();
    }

    #[test]
    fn avx2() {
        if is_x86_feature_detected!("avx2") {
            unsafe { super::test_avx2() };
        }
    }
}
