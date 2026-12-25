//@ [!lean] skip
//! Loops over mutable iterators with several exits: what they wrote has to be
//! given back on every path. `tests/lean_control/written_values.rs` runs some of
//! them.
pub fn second_iterator(a: &mut [u64], b: &mut [u64]) -> u64 {
    let mut bs = b.iter_mut();
    for x in a.iter_mut() {
        if *x == 0 {
            return 83;
        }
        if let Some(y) = bs.next() {
            *y = 1;
        }
    }
    1
}
pub fn two_loops(a: &mut [u64], b: &mut [u64]) -> bool {
    for x in a.iter_mut() {
        *x = 1;
    }
    for y in b.iter_mut() {
        if *y == 3 {
            return false;
        }
        *y = 2;
    }
    true
}
/// The loop is left with a dead iterator over mutable borrows.
pub fn unused_iterator(a: &mut [u64], b: &mut [u64], mut n: u64) -> Option<u64> {
    let _unused = a.iter_mut();
    for x in b.iter_mut() {
        if *x == 1 {
            break;
        }
        *x = 6;
        n = 3;
    }
    Some(n)
}
