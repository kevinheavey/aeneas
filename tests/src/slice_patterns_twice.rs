//@ [!lean] skip
//! Patterns with byte strings in code that Charon duplicates

fn name(s: &u32) -> &[u8] {
    if *s > 4 { b".data" } else { b".tbss" }
}

pub fn either(s: &u32) -> bool {
    matches!(name(s), b".tdata" | b".tbss")
}

pub fn either_or(s: &u32, now: bool) -> bool {
    matches!(name(s), b".tdata" | b".tbss" | b".data") || now
}

pub fn neither(s: &u32, now: bool, rank: u32) -> bool {
    (!matches!(name(s), b".toc" | b".got2") || rank == 34) && (now || !matches!(name(s), b".data"))
}

pub fn copied(s: &u32, now: bool, rank: u32) -> bool {
    (now || *s > 2)
        && (rank == 5
            || matches!(name(s), b".tdata" | b".tbss")
            || (now || rank == 4) && matches!(name(s), b".opd" | b".data"))
}
