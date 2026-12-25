//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-filter-trait-methods
//! Conditions with so many [&&] and [||] that we can't resolve their labels by
//! copying what follows. The joins must not forget the variables that only one
//! of the branches assigns, nor those whose lifetime only one of them ends.

fn high(s: &u32) -> bool {
    *s > 4
}

fn half(x: u64) -> Result<u64, u32> {
    if x > 3 { Ok(x / 2) } else { Err(1) }
}

/// The result is only assigned in the branches
pub fn condition(s: &u32, n: u32, now: bool, r: u32) -> bool {
    (n < 5 || r == 34)
        && (now || !high(s))
        && (n & 1 == 0
            || r == 34 && (n == 3 || n > 7)
            || (now || r == 34) && (n > 9 || n == 1)
            || n == 11 && !high(s))
}

fn name(s: &u32) -> &[u8] {
    if *s > 4 { b".got" } else { b".igot" }
}

pub fn names(s: &u32, now: bool, r: u32) -> bool {
    (!matches!(name(s), b".toc" | b".got2") || r == 34)
        && (now || !high(s))
        && (high(s)
            || matches!(name(s), b".tdata" | b".tbss" | b".ctors" | b".dtors" | b".got2")
            || r == 34 && matches!(name(s), b".opd" | b".toc1")
            || (now || r == 34) && matches!(name(s), b".igot" | b".igot.plt")
            || name(s) == b".got.plt" && !high(s))
}

/// [before] and the iterator are dead after [continue] and [?], and only the
/// latter assigns the result
pub fn pairs(xs: &[u64], s: &u32, n: u32, now: bool, off: &mut u64) -> Result<(), u32> {
    for &x in xs {
        let before = (*off, x);
        if (n < 5 || x == 34) && (now || !high(s)) && (n & 1 == 0 || x > 5 && (n == 3 || n > 7) || now && (n > 9 || x == 1))
        {
            if x == 7 {
                continue;
            }
            *off = half(x)?;
        }
        if (now || x == 34) && (n == 3 || n > 8) || x == 100 && !high(s) {
            *off ^= before.0;
        }
        if x == 9 {
            *off = before.1;
        }
    }
    Ok(())
}

/// The same with a mutable borrow
pub fn segments(xs: &mut [u64], i: usize, s: &u32, n: u32, now: bool, off: &mut u64) -> Result<(), u32> {
    for x in 0..12u64 {
        let segment = &mut xs[i];
        if (n < 5 || x == 34) && (now || !high(s)) && (n & 1 == 0 || x > 5 && (n == 3 || n > 7) || now && (n > 9 || x == 1))
        {
            if x < 4 {
                continue;
            }
            *off = half(x)?;
        }
        if (now || x == 10) && (n == 3 || n > 8) || x == 11 && !high(s) {
            *segment ^= x;
        }
        if x == 9 {
            *off = *segment;
        }
    }
    Ok(())
}

/// Only some paths assign [start], and the others leave the condition
pub fn starts(xs: &[u64], s: &u32, n: u32, now: bool, off: &mut u64) -> Result<Option<u64>, u32> {
    for &x in xs {
        if (n < 5 || x == 34) && (now || !high(s)) && (n & 1 == 0 || x > 5 && (n == 3 || n > 7) || now && (n > 9 || x == 1))
        {
            let start = if x == 7 && (now || n == 5) { 5 } else { half(x)? };
            if start < 9 || now && start == 11 {
                *off = start;
            } else if start == 50 {
                return Ok(Some(x));
            }
        }
        if x == 9 {
            *off ^= x;
        }
    }
    Ok(None)
}
