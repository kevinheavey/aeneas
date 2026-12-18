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

// Each pair of comparisons has two ways to miss a range. Duplicating
// the continuation at every miss exceeds the forward expansion limit.
pub fn bands(x: u32) -> Option<(u32, u32)> {
    let (group, start) = match x {
        1..=3 => (1, 1),
        4..=6 => (2, 4),
        7..=9 => (3, 7),
        10..=12 => (4, 10),
        13..=15 => (5, 13),
        16..=18 => (6, 16),
        25..=27 => (7, 25),
        28..=30 => (8, 28),
        31..=33 => (9, 31),
        34..=36 => (10, 34),
        37..=39 => (11, 37),
        40..=42 => (12, 40),
        _ => return None,
    };
    Some((group, x - start))
}

// Lean can infer Prop for a join of a bool literal and a comparison.
// Reading that result twice keeps the join as a separate let-binding.
pub fn sticky(old: bool, n: u32) -> (bool, u32) {
    let flag = old || n < 4;
    let count = if flag { 0 } else { n };
    (flag, count)
}
