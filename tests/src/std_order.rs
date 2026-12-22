//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Sorting by key, tuple order and other library functions on slices.

pub fn sort_ranges(ranges: &mut [(u64, u64)]) {
    ranges.sort_unstable_by_key(|&(start, _)| start);
}

pub fn sort_pairs(ranges: &mut [(u64, u64, u8)]) {
    ranges.sort_unstable_by_key(|r| (r.0, r.1));
}

pub fn first_min(rows: &[(u32, u8)]) -> Option<&(u32, u8)> {
    rows.iter().min_by_key(|row| row.0)
}

pub fn overlap(rows: &[(u64, u64)]) -> bool {
    rows.windows(2).any(|pair| pair[1].0 < pair[0].1)
}

pub fn pair_before(a: (u32, u8), b: (u32, u8)) -> bool {
    a < b
}

pub fn pair_order(a: (u32, u8), b: (u32, u8)) -> std::cmp::Ordering {
    a.cmp(&b)
}

pub fn ends(s: &[u8], tail: &[u8]) -> bool {
    s.ends_with(tail)
}

pub fn last_word(s: &[u8]) -> Option<(&[u8], &[u8; 4])> {
    s.split_last_chunk()
}

pub fn grow_last(s: &mut [u32]) {
    if let Some(x) = s.last_mut() {
        *x = 7;
    }
}

pub fn emptied(mut v: Vec<u32>) -> Vec<u32> {
    v.clear();
    v
}

pub fn default_in(x: &mut Option<u32>) -> u32 {
    *x.get_or_insert(3)
}

pub fn round_up(x: u64, d: u64) -> u64 {
    x.next_multiple_of(d)
}

pub fn sum_copied(rows: &[u32]) -> u32 {
    let mut total = 0;
    for x in rows.iter().copied() {
        total ^= x;
    }
    total
}

pub fn find_start(rows: &[(u32, u8)], start: u32) -> Option<usize> {
    rows.binary_search_by_key(&start, |row| row.0).ok()
}

pub fn wide(x: u16) -> (i64, i128) {
    (i64::from(x), i128::from(x))
}

pub fn ascii(x: u8) -> bool {
    x.is_ascii()
}

pub fn shift_mask(n: u32) -> i32 {
    -(1 << n)
}

/// Sorting is left out: the order of equal keys is unknown, so it does not reduce.
#[verify::test]
pub fn check_order() {
    assert!(first_min(&[(4, 0), (2, 1), (2, 2)]).unwrap().1 == 1);
    assert!(first_min(&[]).is_none());
    assert!(overlap(&[(1, 5), (4, 6)]));
    assert!(!overlap(&[(1, 5), (5, 6), (7, 8)]));
    assert!(!overlap(&[(1, 5)]));
    assert!(pair_before((1, 2), (1, 3)) && pair_before((1, 9), (2, 0)) && !pair_before((1, 2), (1, 2)));
    assert!(pair_order((3, 0), (2, 9)).is_gt());
}

#[verify::test]
pub fn check_ends() {
    assert!(ends(&[1, 2, 3], &[2, 3]) && ends(&[1], &[]));
    assert!(!ends(&[1, 2, 3], &[1, 2]) && !ends(&[3], &[2, 3]));
    let (rest, word) = last_word(&[9, 1, 2, 3, 4]).unwrap();
    assert!(rest[0] == 9 && word[0] == 1 && word[3] == 4);
    assert!(last_word(&[1, 2, 3]).is_none());
    let mut two = Vec::new();
    two.push(1);
    two.push(2);
    let mut row = [1, 2, 3];
    grow_last(&mut row);
    assert!(row[1] == 2 && row[2] == 7);
    assert!(emptied(two).is_empty());
}

#[verify::test]
pub fn check_values() {
    let mut x = None;
    let stored = default_in(&mut x);
    assert!(stored == 3 && x.is_some());
    assert!(default_in(&mut Some(5)) == 5);
    assert!(round_up(9, 4) == 12 && round_up(8, 4) == 8);
    assert!(wide(65535).0 == 65535 && wide(65535).1 == 65535);
    assert!(sum_copied(&[1, 2, 4]) == 7);
    assert!(find_start(&[(1, 0), (4, 0), (6, 0)], 6) == Some(2));
    assert!(find_start(&[(1, 0), (4, 0), (6, 0)], 5).is_none());
    assert!(ascii(127) && !ascii(128));
    assert!(shift_mask(20) == -1048576);
}
