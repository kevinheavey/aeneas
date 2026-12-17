// Compact Charon control flow uses forward breaks for the short-circuit
// tests, the nested match, the shared return and the drop of the callbacks.
pub fn update(
    first: bool,
    second: bool,
    third: bool,
    old: Option<u8>,
    dst: &mut u8,
    query: impl Fn(u8) -> bool,
    notify: impl FnOnce(u8),
) -> bool {
    if first && (second || third) {
        *dst = 1;
        return true;
    }
    let hit = second && matches!(old, Some(x) if query(x));
    if hit || (third && !first) {
        if let Some(x) = old {
            notify(x);
        }
        *dst = if hit { 2 } else { 3 };
        return false;
    }
    *dst = 4;
    true
}

// This one really has a backedge.
pub fn backedge(mut bit: bool) -> bool {
    while bit {
        bit = false;
    }
    bit
}
