//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// Charon puts the second loop inside the exhaustion arm of the first.
// Each checked add can exit via ?, even after the iterator changes.
pub fn sum(a: &[u8], b: &[u8]) -> Option<u8> {
    let mut total = 0u8;
    for &x in a {
        total = total.checked_add(x)?;
    }
    for &y in b {
        total = total.checked_add(y.checked_add(1)?)?;
    }
    Some(total)
}

// The same control flow with no loans carried by an iterator.
pub fn accumulate(mut i: u8, mut j: u8) -> Option<u8> {
    let mut total = 0u8;
    while i > 0 {
        total = total.checked_add(i)?;
        i -= 1;
    }
    while j > 0 {
        total = total.checked_add(j.checked_add(1)?)?;
        j -= 1;
    }
    Some(total)
}

#[verify::test]
pub fn checks() {
    assert!(sum(&[], &[]).unwrap() == 0);
    assert!(sum(&[2, 4], &[5, 8]).unwrap() == 21);
    assert!(sum(&[250, 6], &[]).is_none());
    assert!(sum(&[250], &[5]).is_none());
    assert!(sum(&[], &[255]).is_none());
    assert!(accumulate(2, 3).unwrap() == 12);
    assert!(accumulate(23, 0).is_none());
    assert!(accumulate(22, 2).is_none());
    assert!(accumulate(0, 255).is_none());
}
