//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Copy a shared borrow out of a shared value in only one branch of an `if`:
//! the copy must not make the join of the branches lose the original.

pub struct Script {
    pub ranks: Vec<u32>,
}

pub struct Section {
    pub flags: u64,
}

pub fn marker(script: Option<&Script>, section: &Section) -> bool {
    script.is_some() && section.flags == 0
}

pub fn option(words: &Option<&[u32]>, wanted: bool, least: &usize) -> bool {
    wanted && !(words.is_some() && words.is_some_and(|w| w.len() > *least))
}

/// The closure captures the option by reference, and copies it for the inner
/// closure.
pub fn captured(last: Option<&u32>, script: Option<&Script>) -> bool {
    last.is_some_and(|last| {
        *last > 1
            && !(script.is_some() && script.is_some_and(|s| s.ranks.len() as u32 > *last))
    })
}

pub fn indexed(last: Option<&u32>, sections: &[Section], i: usize, script: Option<&Script>) -> bool {
    last.is_some_and(|last| {
        *last == 0
            && !(script.is_some() && script.is_some_and(|s| marker(Some(s), &sections[i])))
    })
}
