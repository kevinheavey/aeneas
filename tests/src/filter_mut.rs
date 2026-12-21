//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn live(xs: &mut [u32], row: usize) -> Option<&mut u32> {
    xs.get_mut(row).filter(|v| **v != 0)
}

pub fn slot(xs: &mut [Option<u32>], row: usize) -> Option<&mut u32> {
    let here = xs.get_mut(row)?;
    here.as_mut().filter(|v| **v != 0)
}

pub fn adjust(xs: &mut [Option<u32>], row: usize) -> Option<()> {
    *slot(xs, row)? += 1;
    Some(())
}

pub fn keep(s: Option<u32>, limit: u32) -> Option<u32> {
    s.filter(|v| *v >= limit)
}

pub fn empty<T>() -> Box<[T]> {
    Box::default()
}

pub fn from_default<T: Default>() -> T {
    T::default()
}

#[verify::test]
pub fn test_mutations() {
    let mut xs = [Some(0), Some(8), None];
    assert!(adjust(&mut xs, 0).is_none());
    assert!(adjust(&mut xs, 1).is_some());
    assert!(adjust(&mut xs, 2).is_none());
    assert!(adjust(&mut xs, 3).is_none());
    assert!(xs[0] == Some(0));
    assert!(xs[1] == Some(9));
    assert!(xs[2].is_none());
    assert!(keep(Some(3), 4).is_none());
    assert!(keep(Some(4), 4) == Some(4));
    let mut words = [0, 5];
    assert!(live(&mut words, 0).is_none());
    assert!(live(&mut words, 2).is_none());
    if let Some(n) = live(&mut words, 1) {
        *n = 7;
    }
    assert!(words[0] == 0 && words[1] == 7);
    assert!(empty::<u8>().is_empty());
    assert!(from_default::<Box<[u32]>>().is_empty());
}

#[test]
fn native() {
    test_mutations();
}
