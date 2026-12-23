//@ [!lean] skip
//! Charon does not turn `array[i]` into a call when a crate also indexes slices with
//! its own types
#[derive(Clone, Copy, PartialEq)]
pub struct Id(u32);
impl std::ops::Index<Id> for [u64] {
    type Output = u64;
    #[inline(always)]
    fn index(&self, i: Id) -> &u64 {
        &self[i.0 as usize]
    }
}
impl std::ops::IndexMut<Id> for [u64] {
    #[inline(always)]
    fn index_mut(&mut self, i: Id) -> &mut u64 {
        &mut self[i.0 as usize]
    }
}
impl std::ops::Index<Id> for Vec<u64> {
    type Output = u64;
    fn index(&self, i: Id) -> &u64 {
        &self[i.0 as usize]
    }
}
pub fn get(xs: &[u64], i: Id) -> u64 {
    xs[i]
}
pub fn vget(xs: &Vec<u64>, i: Id) -> u64 {
    xs[i]
}
pub fn set(xs: &mut [u64], i: Id) {
    xs[i] = 3;
}
pub fn plain(xs: &[u32], i: usize) -> u32 {
    xs[i]
}
pub fn r(xs: &[u64]) -> &[u64] {
    &xs[1..]
}
pub fn arr(xs: &[u64; 4], i: usize) -> u64 {
    xs[i]
}
pub fn arrid(xs: &[u64; 4], i: Id) -> u64 {
    xs[i]
}
pub fn arrset(xs: &mut [u32; 4], i: usize) {
    xs[i] = 1;
}
pub fn arrr(xs: &[u32; 4], i: usize) -> &[u32] {
    &xs[i..]
}
pub struct Rec {
    pub rows: [[u32; 4]; 8],
    pub n: u32,
}
pub fn nested(r: &mut Rec, i: usize, j: usize) -> u32 {
    r.rows[i][j] += r.n;
    if r.rows[j][i] == 2 {
        r.rows[i][0]
    } else {
        r.rows[0][j]
    }
}
pub fn refs(r: &mut Rec, i: usize) -> &mut u32 {
    &mut r.rows[i][1]
}
pub fn sum(xs: &[u32; 8]) -> u32 {
    let mut n = 0u32;
    let mut i = 0;
    while i < 8 {
        n ^= xs[i];
        i += 1;
    }
    n
}
pub fn fill(xs: &mut [u32; 8]) {
    let mut i = 0;
    while i < 8 {
        xs[i] = xs[7 - i];
        i += 1;
    }
}
