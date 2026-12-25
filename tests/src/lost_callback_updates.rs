//@ [!lean] skip
//@ [lean] known-failure
//! We can't inline these functions into all their callers, and the structure
//! [Fn] of the Lean library doesn't say what the callback writes to its
//! argument. The result of the callback has the type of a value with an updated
//! argument: Lean would accept a translation which takes its second component
//! for the new value of [*x].

pub fn kept(x: &mut u32, f: impl Fn(&mut u32) -> (u32, u32)) {
    f(x);
}

pub fn recursive(x: &mut u32, n: u32, f: &impl Fn(&mut u32) -> (u32, u32)) {
    if n > 0 {
        f(x);
        recursive(x, n - 1, f)
    }
}
