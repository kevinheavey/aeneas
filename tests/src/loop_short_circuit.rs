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

pub struct Segment {
    pub last: usize,
    pub flags: u32,
}

/// The guard has many exits, and uses a reference to the mutable borrow
pub fn extend(
    segments: &mut Vec<Segment>,
    xs: &[Named],
    a: bool,
    b: bool,
    c: bool,
    skip: u64,
) {
    for (pos, x) in xs.iter().enumerate() {
        let mut flags = 1;
        if x.flags == skip || !a && b && x.flags & 2 == 0 || c && x.name.len() == 0 {
            continue;
        }
        if a && b || c && x.flags & 4 != 0 && (x.flags & 8 != 0 || is_short(x.name.as_slice())) {
            flags |= 2;
        }
        match segments.last_mut() {
            Some(seg)
                if (a
                    || seg.flags == flags
                    || !b && c && seg.flags & 2 != 0 && (flags & 2 != 0 || is_short(x.name.as_slice()) && x.flags & 4 == 0)
                    || !c && (!b || flags != 3 && pos != 3) && (flags | 4) == 5)
                    && (!c || b && x.flags != 7 || a)
                    && x.flags != 9 =>
            {
                seg.last = pos;
                seg.flags |= flags;
            }
            _ => segments.push(Segment { last: pos, flags }),
        }
    }
}

/// Only one path ends the reborrow of the iterator over shared borrows
pub fn mask(xs: &[Named], order: &[usize], long: bool, names: &[Named]) -> u64 {
    let mut n = 0u64;
    for (_pos, &i) in order.iter().enumerate() {
        if !long && xs[i].flags == 0 && names.iter().any(|k| k.name.len() == xs[i].name.len()) {
            continue;
        }
        let mut flags = xs[i].flags;
        if long && flags == 3 && is_short(xs[i].name.as_slice()) {
            flags |= 1;
        }
        if flags == 2 {
            n ^= 3;
            continue;
        }
        let g = Some(&xs[i]).filter(|_| long).map_or(flags, |x| x.flags);
        if names.iter().any(|k| k.name.len() == g as usize) || xs[i].flags == 4 {
            n ^= flags;
        }
    }
    n
}

/// We join contexts after an iterator over mutable borrows is exhausted, and
/// before we end the borrow of the vector
pub fn clear_and_push(v: &mut Vec<u32>, none: &mut bool) {
    let mut found = false;
    for x in v.iter_mut() {
        if *x == 3 {
            *x = 0;
            found = true;
        }
    }
    if !found {
        *none = true;
    }
    v.push(4);
}
