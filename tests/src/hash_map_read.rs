//@ [!lean] skip
//@ [lean] subdir=HashMapRead
//! Reading from the standard maps and sets, and other small library functions
#![feature(register_tool)]
#![register_tool(verify)]
use std::borrow::Cow;
use std::collections::{HashMap, HashSet};

pub fn map_len(m: &HashMap<u32, u64>) -> usize {
    m.len()
}

pub fn map_is_empty(m: &HashMap<u32, u64>) -> bool {
    m.is_empty()
}

pub fn map_get(m: &HashMap<u32, u64>, k: u32) -> Option<&u64> {
    m.get(&k)
}

pub fn map_get_or(m: &HashMap<u32, u64>, k: u32, other: u64) -> u64 {
    if m.is_empty() {
        return other;
    }
    m.get(&k).copied().unwrap_or(other)
}

pub fn set_len(s: &HashSet<u32>) -> usize {
    s.len()
}

pub fn narrow(x: u32) -> Option<u16> {
    u16::try_from(x).ok()
}

pub fn message(x: u32) -> String {
    format!("bad value {x}")
}

pub fn in_range(r: std::ops::Range<u32>, x: u32) -> bool {
    r.contains(&x)
}

pub fn has_prefix(s: &[u8], p: &[u8]) -> bool {
    s.starts_with(p)
}

pub fn clone_option(x: &Option<u32>) -> Option<u32> {
    x.clone()
}

pub fn find(s: &[u32], x: u32) -> Result<usize, usize> {
    s.binary_search(&x)
}

pub fn borrowed(s: &str) -> Cow<'_, str> {
    Cow::from(s)
}

pub fn lossy_len(s: &[u8]) -> usize {
    String::from_utf8_lossy(s).into_owned().len()
}

pub fn messages(a: &str, b: &String, c: &Cow<'_, str>) -> String {
    format!("{a} {b} {c}")
}

pub fn map_contains(m: &HashMap<u32, u64>, k: u32) -> bool {
    m.contains_key(&k)
}

#[verify::test]
pub fn check() {
    assert!(narrow(0xffff) == Some(0xffff));
    assert!(narrow(0x10000).is_none());
    assert!(in_range(2..4, 2) && in_range(2..4, 3));
    assert!(!in_range(2..4, 4) && !in_range(2..4, 1));
    assert!(has_prefix(&[1, 2, 3], &[1, 2]) && has_prefix(&[1], &[]));
    assert!(!has_prefix(&[1], &[1, 2]) && !has_prefix(&[1, 2], &[2]));
    assert!(clone_option(&Some(3)) == Some(3));
    assert!(matches!(find(&[1, 4, 9], 4), Ok(1)));
    assert!(matches!(find(&[1, 4, 9], 5), Err(2)));
    assert!(borrowed("abc").into_owned().len() == 3);
    assert!(lossy_len(&[0x61, 0xc3, 0xa9]) == 3);
}
