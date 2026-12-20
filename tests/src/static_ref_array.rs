//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// Borrow an array whose elements themselves borrow static data.
const KEYS: [&[u8]; 3] = [b"alpha", b"beta", b""];
static LIMITS: [&u32; 2] = [&19, &37];

pub fn known(key: &[u8]) -> bool {
    KEYS.contains(&key)
}

pub fn limit(index: usize) -> u32 {
    *LIMITS[index]
}

#[verify::test]
pub fn check() {
    assert!(known(b""));
    assert!(known(b"alpha"));
    assert!(known(b"beta"));
    assert!(!known(b"bet"));
    assert!(!known(b"Beta"));
    assert!(limit(0) == 19);
    assert!(limit(1) == 37);
}

#[test]
fn native() {
    check();
}
