//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Conversions to `&dyn Fn` of closures which capture values that contain shared
//! borrows, and which may return them.
#![feature(register_tool)]
#![register_tool(verify)]

fn count<'a>(f: &dyn Fn() -> Vec<&'a str>) -> usize {
    f().len()
}
fn names<'a>(inputs: &[&'a str]) -> Vec<&'a str> {
    inputs.to_vec()
}
pub fn call(inputs: &[&str]) -> usize {
    count(&|| names(inputs))
}
pub struct Input<'l> {
    pub path: &'l [u8],
}
/// The captured value is used again afterwards.
pub fn after(inputs: &[Input<'_>]) -> usize {
    let n = {
        let f: &dyn Fn(usize) -> usize = &|i| inputs[i].path.len();
        f(0) + f(1)
    };
    n + inputs[0].path.len()
}
fn longest<'l>(n: usize, f: &dyn Fn(usize) -> &'l [u8]) -> &'l [u8] {
    let mut best: &'l [u8] = &[];
    for i in 0..n {
        let x = f(i);
        if x.len() > best.len() {
            best = x;
        }
    }
    best
}
pub fn longest_of<'l>(xs: &'l [&'l [u8]], at: &[usize]) -> &'l [u8] {
    longest(at.len(), &|i| xs[at[i]])
}

#[verify::test]
pub fn results() {
    assert!(call(&["a", "b"]) == 2);
    assert!(after(&[Input { path: &[1] }, Input { path: &[2, 3] }]) == 4);
    let xs: [&[u8]; 3] = [&[1], &[2, 3], &[4, 5, 6]];
    let x = longest_of(&xs, &[0, 1]);
    assert!(x.len() == 2 && x[0] == 2);
}

#[test]
fn native() {
    results();
}
