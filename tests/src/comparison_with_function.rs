//@ [!lean] skip
//@ charon-args=--no-code-duplication
//! The branches of an [if] return a boolean and a backward function, and only
//! the second one compares: Lean needs the type of the pair to use the boolean.

pub fn any_below(xs: &mut [u64], a: &mut [u64], n: u64) -> bool {
    xs.iter_mut().any(|x| {
        *x ^= 1;
        if n & 1 < 1 {
            return false;
        }
        a[1] = a[2];
        n & 7 < 3
    })
}
