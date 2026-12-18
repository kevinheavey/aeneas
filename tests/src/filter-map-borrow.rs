//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// The returned reference comes from a tuple argument, not from the
// captured flag or index slice.
pub fn pick<'a>(xs: &'a [u64], live: bool, members: &[usize]) -> Option<&'a u64> {
    xs.iter()
        .enumerate()
        .filter_map(|(i, x)| ((*x != 0 && live) || members.contains(&i)).then_some(x))
        .next()
}

#[verify::test]
pub fn checks() {
    let xs = [0, 9, 7];
    assert!(pick(&xs, false, &[]).is_none());
    assert!(*pick(&xs, true, &[]).unwrap() == 9);
    assert!(*pick(&xs, true, &[0]).unwrap() == 0);
    assert!(*pick(&xs, false, &[2]).unwrap() == 7);
}
