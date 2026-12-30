pub fn b2(xs: &[u32], ids: &[u32]) -> Vec<u32> {
    let mut ids = ids;
    xs.iter().map(|&x| { ids = &ids[1..]; x }).collect()
}
