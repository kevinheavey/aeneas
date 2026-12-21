// The external call's result is an input to the Lean model.
pub fn query(x: u32) -> bool {
    x == 7
}

pub fn through(x: u32) -> bool {
    query(x)
}

pub fn install(run: bool, x: u32, dst: &mut u32) -> bool {
    if !run {
        return false;
    }
    if through(x) {
        *dst = x;
        return true;
    }
    false
}
