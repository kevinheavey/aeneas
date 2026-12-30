pub fn parts(dense: &[(usize, u32)]) -> Vec<usize> {
    dense.chunk_by(|a, b| a.0 == b.0).map(|dense| dense.len()).collect()
}
