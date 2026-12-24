//@ [!lean] skip
//@ [lean] known-failure
//! As `dyn_closure_borrows.rs`, but the captured value contains mutable borrows.
pub fn after(inputs: &[&mut [u8]]) -> usize {
    let f: &dyn Fn(usize) -> usize = &|i| inputs[i].len();
    f(0) + f(1)
}
