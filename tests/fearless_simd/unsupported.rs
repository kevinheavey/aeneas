use fearless_simd::{prelude::*, u8x16, x86::Sse2};

pub fn unsupported(s: Sse2, data: &[u8]) -> u64 {
    u8x16::from_slice(s, data).simd_ne(0u8).to_bitmask()
}
