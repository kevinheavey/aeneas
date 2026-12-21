//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn fill<T: Clone>(value: &T, count: usize) -> Box<[T]> {
    let mut entries = Vec::with_capacity(count);
    entries.resize_with(count, || value.clone());
    entries.into_boxed_slice()
}

pub fn absent<T>(len: usize) -> Vec<Option<T>> {
    let mut entries = Vec::new();
    entries.resize_with(len, || None);
    entries
}

pub fn generate(mut entries: Vec<u32>, len: usize, mut start: u32) -> Box<[u32]> {
    entries.resize_with(len, move || {
        let next = start;
        start += 1;
        next
    });
    entries.into_boxed_slice()
}

pub fn hint<I: Iterator>(iter: I) -> (usize, Option<usize>) {
    iter.size_hint()
}

#[verify::test]
pub fn positions() {
    let mut it = [9u32, 7].into_iter();
    assert!(it.size_hint() == (2, Some(2)));
    assert!(it.next() == Some(9));
    assert!(hint(it) == (1, Some(1)));
    let empty: [usize; 0] = [];
    assert!(hint(empty.into_iter()) == (0, Some(0)));
}

#[verify::test]
pub fn sizes() {
    let filled = fill(&23u32, 3);
    assert!(filled.len() == 3);
    assert!(filled[0] == 23 && filled[2] == 23);
    let holes = absent::<u32>(3);
    assert!(holes.len() == 3 && holes[1].is_none());
    let mut values = Vec::new();
    values.push(17);
    let items = generate(values, 4, 2);
    assert!(items.len() == 4 && items[0] == 17);
    assert!(items[1] == 2 && items[2] == 3 && items[3] == 4);
}

#[verify::test]
pub fn no_calls() {
    let mut values = Vec::new();
    values.push(3);
    values.push(8);
    assert!(generate(values, 1, u32::MAX)[0] == 3);
    assert!(generate(Vec::new(), 0, u32::MAX).is_empty());
}

#[test]
fn native() {
    positions();
    sizes();
    no_calls();
}
