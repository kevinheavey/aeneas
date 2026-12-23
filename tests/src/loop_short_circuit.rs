//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! In the loops below, a branch of the condition borrows from the shared
//! slice, and the other one does not
pub struct Named {
    pub flags: u64,
    pub name: Vec<u8>,
}

fn is_short(name: &[u8]) -> bool {
    name.len() == 3
}

pub fn count_short(xs: &[Named], enabled: bool) -> u64 {
    let mut n = 0;
    let mut i = 0;
    while i < xs.len() {
        if enabled && is_short(xs[i].name.as_slice()) {
            n += 1;
        }
        i += 1;
    }
    n
}

pub fn plt_flags(xs: &[Named], enabled: bool, order: &[usize]) -> u64 {
    let mut all = 0;
    for &i in order {
        let mut flags = xs[i].flags;
        if enabled && flags == 1 && matches!(xs[i].name.as_slice(), b".plt" | b".iplt") {
            flags |= 4;
        }
        all ^= flags;
    }
    all
}
