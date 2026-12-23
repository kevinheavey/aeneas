//@ [!lean] skip
//@ charon-args=--include=core::convert::num::_::_::call_once
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// The model of `from` cannot fail, so using it as a value lifts it.
pub fn widen(x: Option<u32>) -> Option<u64> {
    x.map(u64::from)
}

pub fn index(x: Option<u8>) -> usize {
    x.map_or(7, usize::from)
}

#[verify::test]
pub fn read() {
    assert!(widen(Some(u32::MAX)).unwrap() == 0xffff_ffff);
    assert!(widen(None).is_none());
    assert!(index(Some(200)) == 200 && index(None) == 7);
}

#[test]
fn rust_items() {
    read();
}
