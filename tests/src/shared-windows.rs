//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// The two arguments to the hint are distinct shared copies of one loan.
// Both survive long enough to meet in the loop's region abstraction.
pub fn floor(mut xs: &[u32], key: u32) -> Option<u32> {
    if *xs.first()? > key {
        return None;
    }
    while xs.len() > 1 {
        let mid = xs.len() / 2;
        xs = std::hint::select_unpredictable(
            xs[mid] <= key,
            &xs[mid..],
            &xs[..xs.len() - mid],
        );
    }
    Some(*xs.first()?)
}

#[verify::test]
pub fn windows() {
    assert!(floor(&[], 0).is_none());
    assert!(floor(&[7], 6).is_none());
    assert!(floor(&[7], 7).unwrap() == 7);
    let xs = [1, 3, 3, 6, 8];
    assert!(floor(&xs, 1).unwrap() == 1);
    assert!(floor(&xs, 5).unwrap() == 3);
    assert!(floor(&xs, 6).unwrap() == 6);
    assert!(floor(&xs, 9).unwrap() == 8);
    assert!(floor(&[1, 2, 3, 4], 2).unwrap() == 2);
}

#[cfg(test)]
#[test]
fn test_windows() {
    windows();
}
