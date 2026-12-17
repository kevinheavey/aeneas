//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

#[verify::test]
pub fn nested_iterators() {
    let holes = vec![1_usize, 2, 5];
    let incoming = vec![7_usize];
    let mut out = Vec::new();
    let mut put = |i: usize, value: usize| out.push((i, value));
    for (&i, &v) in holes.iter().zip(&incoming) {
        put(i, v);
    }
    let mut donors = (3_usize..6).rev().filter(|i| !holes.contains(i));
    for &i in holes[1..].iter().filter(|&&i| i < 4) {
        put(i, donors.next().unwrap());
    }
    assert!(out.len() == 2 && out[0] == (1, 7) && out[1] == (2, 4));
    assert!(donors.next() == Some(3));
    assert!(donors.next().is_none());
    assert!(failed(Err(5)));
    assert!(!failed(Ok(0)));
}

fn failed(result: Result<usize, usize>) -> bool {
    result.is_err()
}
