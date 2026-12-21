//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::slice::Iter;

pub fn duplicate<'a, T>(it: &Iter<'a, T>) -> Iter<'a, T> {
    it.clone()
}

#[verify::test]
pub fn position() {
    let xs = [4u8, 5, 6];
    let mut values = xs.iter().map(|&x| x);
    assert!(values.next() == Some(4));
    let mut copy = values.clone();
    assert!(values.next() == Some(5));
    assert!(values.next() == Some(6));
    assert!(values.next().is_none());
    assert!(copy.next() == Some(5));
    assert!(copy.next() == Some(6));
    assert!(copy.next().is_none());
}

#[test]
fn rust_positions() {
    struct NoClone;
    let xs = [NoClone];
    let mut it = xs.iter();
    assert!(duplicate(&it).next().is_some());
    assert!(it.next().is_some());
    assert!(duplicate(&it).next().is_none());
    position();
}
