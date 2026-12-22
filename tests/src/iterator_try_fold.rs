//@ [!lean] skip
//@ charon-args=--exclude=core::ops::try_trait::Residual
#![feature(register_tool)]
#![register_tool(verify)]
//! `try_fold`. `Try` and `Residual` are mutually recursive, so Charon only turns
//! the associated types of `Try` into parameters if `Residual` is excluded.

pub fn all_small(rows: &[u32]) -> Option<u32> {
    rows.iter().try_fold(0, |a, x| if *x < 9 { Some(a | *x) } else { None })
}

pub fn first_large(rows: &[u32]) -> Result<u32, usize> {
    let mut seen = 0;
    rows.iter().copied().try_fold(0, |a, x| {
        seen += 1;
        if x < 9 { Ok(a | x) } else { Err(seen) }
    })
}

/// `?` still works.
pub fn next_row(rows: &[u32]) -> Option<u32> {
    let x = rows.first()?;
    x.checked_add(1)
}

#[verify::test]
pub fn check_folds() {
    assert!(all_small(&[1, 2, 4]) == Some(7));
    assert!(all_small(&[1, 9, 4]).is_none());
    assert!(all_small(&[]) == Some(0));
    assert!(first_large(&[1, 2, 4]) == Ok(7));
    assert!(first_large(&[1, 2, 9, 10]) == Err(3));
    assert!(next_row(&[6]) == Some(7));
}
