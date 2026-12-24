//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Closures which return an iterator that contains another closure.
pub fn halves(rows: &[Vec<u32>]) -> Vec<u32> {
    rows.iter().flat_map(|r| r.iter().map(|x| *x / 2)).collect()
}
pub fn shifted(rows: &[Vec<u32>], k: u32) -> Vec<u32> {
    rows.iter()
        .flat_map(|r| r.iter().map(move |x| *x ^ k))
        .collect()
}
/// The inner closure captures borrows.
pub fn lookup(rows: &[Vec<usize>], table: &[u32]) -> Vec<u32> {
    rows.iter()
        .flat_map(|r| r.iter().map(|x| table[*x]))
        .collect()
}
pub struct File<'l> {
    pub ids: Vec<usize>,
    pub names: &'l [u32],
}
pub fn names<'l>(files: &[File<'l>], base: usize) -> Vec<(usize, u32)> {
    files
        .iter()
        .enumerate()
        .flat_map(|(i, f)| f.ids.iter().map(move |x| (i ^ base, f.names[*x])))
        .collect()
}
