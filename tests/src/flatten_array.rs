//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn compact<T>(xs: [Option<T>; 5]) -> Vec<T> {
    xs.into_iter().flatten().collect()
}

// The flattened item contains two different borrows, in reverse order.
// Neither lifetime can be inferred from the number of generic arguments.
pub fn pairs<'a, 'b>(a: &'a str, b: &'b str) -> impl Iterator<Item = (&'b str, &'a str)> {
    [None, Some((b, a)), None, Some((b, a))]
        .into_iter()
        .flatten()
}

pub fn collect_pairs<'a, 'b>(a: &'a str, b: &'b str) -> Vec<(&'b str, &'a str)> {
    pairs(a, b).collect()
}

#[verify::test]
pub fn present() {
    let xs = compact([None, Some(1u8), Some(1), None, Some(3)]);
    assert!(xs.len() == 3);
    assert!(xs[0] == 1 && xs[1] == 1 && xs[2] == 3);
    let empty = compact([None::<u32>, None, None, None, None]);
    assert!(empty.is_empty());

    let ys = collect_pairs("left", "right");
    assert!(ys.len() == 2);
    assert!(ys[0].0 == "right");
    assert!(ys[1].1 == "left");
}

#[verify::test]
pub fn advance() {
    let mut it = [[1u16, 2], [3, 4]].into_iter().flatten();
    assert!(matches!(it.next(), Some(1)));
    assert!(matches!(it.next(), Some(2)));
    assert!(matches!(it.next(), Some(3)));
    assert!(matches!(it.next(), Some(4)));
    assert!(it.next().is_none());
    assert!(it.next().is_none());

    let mut one = Some(7u64).into_iter();
    assert!(matches!(one.next(), Some(7)));
    assert!(one.next().is_none());
}

#[test]
fn native() {
    present();
    advance();
}
