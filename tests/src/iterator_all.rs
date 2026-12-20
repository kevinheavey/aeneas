//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn cleared(xs: &[u8]) -> (bool, Option<u8>) {
    let mut it = xs.iter();
    let ok = it.all(|&x| {
        assert!(x != 255);
        x == 0
    });
    (ok, it.next().copied())
}

pub fn sequential(mut it: impl Iterator<Item = u8>) -> (bool, Option<u8>) {
    let mut prev = 0_u8;
    let ok = it.all(move |x| {
        prev = prev.wrapping_add(1);
        x == prev
    });
    (ok, it.next())
}

#[verify::test]
pub fn check() {
    assert!(matches!(cleared(&[]), (true, None)));
    assert!(matches!(cleared(&[0, 0, 0]), (true, None)));
    assert!(matches!(cleared(&[0, 3, 255]), (false, Some(255))));
    assert!(matches!(sequential([1, 2, 3].into_iter()), (true, None)));
    assert!(matches!(
        sequential([1, 2, 2, 9].into_iter()),
        (false, Some(9))
    ));
}

#[test]
fn native() {
    check();
}
