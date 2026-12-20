//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn split(xs: &[u16], key: u16) -> (Vec<u16>, Vec<u16>) {
    xs.iter().partition(|&&x| x == key)
}

pub fn generic(iter: impl Iterator<Item = u16>) -> (Vec<u16>, Vec<u16>) {
    iter.partition(|&x| x < 3)
}

#[verify::test]
pub fn borrowed() {
    let (small, large) = generic([7_u16, 2, 3, 1].into_iter());
    assert!(small.len() == 2 && small[0] == 2 && small[1] == 1);
    assert!(large.len() == 2 && large[0] == 7 && large[1] == 3);
    let (hits, rest) = split(&[2, 1, 2, 3, 1], 2);
    assert!(hits.len() == 2 && hits[0] == 2 && hits[1] == 2);
    assert!(rest.len() == 3 && rest[0] == 1 && rest[1] == 3 && rest[2] == 1);
    let (a, b) = split(&[], 1);
    assert!(a.is_empty() && b.is_empty());
}

#[verify::test]
pub fn stateful() {
    let mut iter = [42_u8, 7, 9, 7, 3].into_iter();
    assert!(iter.next() == Some(42));
    let mut take = false;
    let (mut yes, no): (Vec<_>, Vec<_>) = iter.partition(move |_| {
        take = !take;
        take
    });
    assert!(yes.len() == 2 && yes[0] == 7 && yes[1] == 7);
    assert!(no.len() == 2 && no[0] == 9 && no[1] == 3);
    yes.extend(no);
    assert!(yes.len() == 4 && yes[2] == 9 && yes[3] == 3);
}

#[verify::test]
pub fn extend() {
    let mut v = Vec::new();
    v.extend([4_u8, 5]);
    v.extend(&[7_u8, 8][..]);
    v.extend(core::iter::once(9));
    assert!(v.len() == 5);
    assert!(v[0] == 4 && v[1] == 5 && v[2] == 7 && v[3] == 8 && v[4] == 9);
}

#[test]
fn native() {
    borrowed();
    stateful();
    extend();
}
