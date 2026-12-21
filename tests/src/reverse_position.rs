//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn last_equal(xs: &[u8], key: u8) -> Option<usize> {
    xs.iter().rposition(|x| *x == key)
}

#[verify::test]
pub fn relative_positions() {
    let xs = [8u8, 5, 7, 5, 4];
    assert!(last_equal(&[], 5).is_none());
    assert!(last_equal(&xs, 9).is_none());
    assert!(last_equal(&xs, 8) == Some(0));
    assert!(last_equal(&xs, 5) == Some(3));
    assert!(last_equal(&xs, 4) == Some(4));
    let mut it = xs.iter();
    assert!(it.next().copied() == Some(8));
    assert!(it.rposition(|x| *x == 5) == Some(2));
    assert!(it.next().copied() == Some(5));
    assert!(it.rposition(|x| *x == 5).is_none());
    assert!(it.next().is_none());
}

#[test]
fn native() {
    relative_positions();
}
