include!("kernels.rs");
fn main() {
    let level = fearless_simd::Level::new();
    let avx2 = level.as_avx2();
    let s = level.as_sse2().unwrap();
    let data = [1, 2, 3, 4, 0, 7, 9, 9, 1, 2, 3, 4, 5, 6, 7, 8];
    assert_eq!(offsets::matches(s, &data, 0x04030201, 0x0807060504030201), 0xff1f);
    for n in 0..=128 {
        for i in 0..=n {
            let mut xs = vec![1; n];
            if i < n {
                xs[i] = 0;
            }
            // SAFETY: SSE2 is guaranteed on x86-64. Check the full AVX2 feature set.
            unsafe {
                if avx2.is_some() {
                    assert_eq!(nul_len_avx2(&xs), i);
                }
                assert_eq!(nul_len_sse2(&xs), i);
            }
        }
    }
    let Some(avx2) = avx2 else {
        println!("Native SSE2 scanner passed. Skipping native AVX2 tests on this CPU.");
        return;
    };
    let mut state = 0x12345678_u32;
    for x in 0..4096usize {
        let mut next = || {
            state = state.wrapping_mul(1664525).wrapping_add(1013904223);
            state
        };
        let b = std::array::from_fn(|i| (x + i * 19) as u8);
        let lo = std::array::from_fn(|_| next());
        let hi = std::array::from_fn(|_| next());
        let expected = b
            .iter()
            .zip(lo.iter().chain(&hi))
            .fold(0u32, |acc, (b, w)| {
                acc.wrapping_add((b.to_ascii_lowercase() as u32).wrapping_mul(*w))
            });
        assert_eq!(fhash::block(avx2, &b, &lo, &hi), expected);
    }
    println!(
        "Native SSE2 and AVX2 scanners passed 8385 cases per backend. Native hash passed 4096 cases."
    );
}
