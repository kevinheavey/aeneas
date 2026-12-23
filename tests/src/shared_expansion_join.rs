//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! A branch reads a part of a shared structure which also contains mutable
//! borrows.
pub struct Secs<'l> {
    pub p: Vec<&'l mut [u32]>,
    pub xs: Vec<u64>,
}
pub struct Dy {
    pub shared: bool,
    pub n: u64,
}
pub struct Layout<'l> {
    pub pie: bool,
    pub dy: Dy,
    pub secs: Secs<'l>,
    pub lld: bool,
}
pub fn joined(l: &Layout<'_>) -> u64 {
    let b = if l.pie { l.dy.n } else { 2 };
    (l.secs.xs.len() as u64).wrapping_add(b)
}
pub fn with_borrow<'a>(l: &'a Layout<'_>) -> (u64, &'a Vec<u64>) {
    let b = if l.pie { l.dy.n } else { 2 };
    (b, &l.secs.xs)
}
