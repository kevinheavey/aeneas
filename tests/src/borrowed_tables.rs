//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! Constant tables which contain borrows

/// The time that Lean takes must not grow exponentially with the number of
/// elements
const NAMES: [&[u8]; 24] = [
    b".a0",
    b".bb1",
    b".ccc2",
    b".dddd3",
    b".eeeee4",
    b".ffffff5",
    b".ggggggg6",
    b".h7",
    b".aa8",
    b".bbb9",
    b".cccc10",
    b".ddddd11",
    b".eeeeee12",
    b".fffffff13",
    b".g14",
    b".hh15",
    b".aaa16",
    b".bbbb17",
    b".ccccc18",
    b".dddddd19",
    b".eeeeeee20",
    b".f21",
    b".gg22",
    b".hhh23",
];
static PAIRS: [(&[u8], u32); 3] = [(b"a", 1), (b"b", 2), (b"cd", 3)];
const ROWS: &[&[u8]] = &[b"ab", b"c", b""];

pub fn name(i: usize) -> &'static [u8] {
    NAMES[i]
}

fn equal(a: &[u8], b: &[u8]) -> bool {
    if a.len() != b.len() {
        return false;
    }
    for i in 0..a.len() {
        if a[i] != b[i] {
            return false;
        }
    }
    true
}

pub fn rank(name: &[u8]) -> usize {
    let mut i = 0;
    while i < NAMES.len() {
        if equal(NAMES[i], name) {
            return i;
        }
        i += 1;
    }
    NAMES.len()
}

pub fn value(name: &[u8]) -> u32 {
    let mut found = 0;
    for (key, value) in &PAIRS {
        if equal(key, name) {
            found = *value;
        }
    }
    found
}

/// The table is read in an inner loop, and a row of it is kept
pub fn longest(names: &[&[u8]]) -> &'static [u8] {
    let mut best: &'static [u8] = b"";
    for name in names {
        for row in ROWS {
            if row.len() <= name.len() && row.len() > best.len() {
                best = row;
            }
        }
    }
    best
}

pub fn sum(indices: &[usize]) -> u32 {
    let mut sum = 0u32;
    for i in indices {
        if *i < PAIRS.len() {
            sum += PAIRS[*i].1 + ROWS[*i].len() as u32;
        }
    }
    sum
}
