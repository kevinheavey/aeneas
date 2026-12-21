//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn ranks(xs: &[(u8, usize)]) -> bool {
    xs.is_sorted_by_key(|&(rank, _)| rank)
}

pub fn counted(xs: &[u8], limit: usize) -> bool {
    let mut visited = 0usize;
    xs.is_sorted_by_key(move |&x| {
        visited += 1;
        assert!(visited <= limit);
        x
    })
}

#[verify::test]
pub fn test_sorted() {
    assert!(ranks(&[]));
    assert!(ranks(&[(1, 7), (1, 0), (3, 2)]));
    assert!(!ranks(&[(1, 7), (3, 0), (1, 2)]));
    assert!(counted(&[3], 1));
    assert!(!counted(&[3, 2, 1], 2));
}

#[test]
fn native_sorted() {
    test_sorted();
    assert!(std::panic::catch_unwind(|| counted(&[0], 0)).is_err());
    assert!(std::panic::catch_unwind(|| counted(&[1, 2, 1], 2)).is_err());
}
