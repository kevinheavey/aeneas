//@ [!lean] skip
//@ charon-args=--mir=optimized
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `vec![a, b]` in optimized MIR, as in dependencies

pub fn two(a: u32, b: u32) -> Vec<u32> {
    vec![a, b]
}

pub fn nested(a: u32) -> Vec<Vec<u32>> {
    vec![vec![a], vec![], vec![1, 2, a ^ 3]]
}

pub fn branches(a: u32, keep: bool) -> Vec<u32> {
    if keep || a > 3 {
        vec![a, 1]
    } else {
        vec![if a > 1 { 4 } else { a }]
    }
}

/// The function can return between the allocation and the write
pub fn question(a: Option<u32>) -> Option<Vec<u32>> {
    Some(vec![a?, 3])
}

pub fn in_loop(xs: &[u32]) -> Vec<u32> {
    let mut r = vec![7];
    for x in xs {
        let mut t = vec![*x, 2];
        t.push(1);
        r.extend_from_slice(&t);
    }
    r
}

pub fn borrows<'a>(a: &'a [u32], b: &'a [u32]) -> Vec<&'a [u32]> {
    vec![a, b]
}

pub fn boxed(a: u32) -> Box<u32> {
    Box::new(a)
}
