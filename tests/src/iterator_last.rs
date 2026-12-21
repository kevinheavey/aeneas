//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn last<I: Iterator>(items: I) -> Option<I::Item> {
    items.last()
}

pub fn rightmost(xs: &[u8]) -> Option<&u8> {
    xs.iter().filter_map(|x| (*x < 5).then_some(x)).last()
}

#[verify::test]
pub fn filtered() {
    let xs = [2u8, 7, 3, 6];
    assert!(rightmost(&xs).copied() == Some(3));
    assert!(rightmost(&[9, 5]).is_none());
    assert!(rightmost(&[]).is_none());
    let mut it = xs.iter();
    assert!(it.next().copied() == Some(2));
    assert!(last(it).copied() == Some(6));
}

#[test]
fn native() {
    filtered();
}
