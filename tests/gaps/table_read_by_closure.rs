pub fn gather(f: impl Fn(u32) -> Option<u32>, xs: &[u32], out: &mut Vec<u32>) {
    for &x in xs { if let Some(v) = f(x) { out.push(v) } }
}
pub fn store(rows: &mut [&mut [u32]], xs: &[u32]) { for &x in xs { rows[x as usize][0] = x; } }
pub fn both(rows: &mut [&mut [u32]], xs: &[u32], out: &mut Vec<u32>) {
    gather(|x| Some(rows[x as usize][0]), xs, out);
    store(rows, xs);
}
