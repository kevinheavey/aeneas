//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `try_for_each` becomes a loop which stops at the first failure
use std::ops::ControlFlow;

pub fn sum(xs: &[u32], start: u32) -> Option<u32> {
    let mut n = start;
    xs.iter().try_for_each(|&x| {
        n = n.checked_add(x)?;
        Some(())
    })?;
    Some(n)
}

/// What the closure wrote before the failure is still there
pub fn count(range: std::ops::Range<usize>, xs: &[u32]) -> (usize, Result<(), u32>) {
    let mut k = 0;
    let r = range.into_iter().try_for_each(|i| {
        if xs[i] > 3 {
            return Err(xs[i]);
        }
        k += 1;
        Ok(())
    });
    (k, r)
}

/// The iterator still has the items after the failure
pub fn rest(xs: &[u32]) -> (bool, Option<u32>) {
    let mut it = xs.iter();
    let r = it.try_for_each(|&x| if x == 2 { None } else { Some(()) });
    (r.is_some(), it.next().copied())
}

pub fn borrowed(it: &mut std::slice::Iter<'_, u32>, out: &mut Vec<u32>) -> bool {
    it.try_for_each(|&x| {
        out.push(x);
        if x == 2 { Err(()) } else { Ok(()) }
    })
    .is_ok()
}

pub fn flow(xs: &[u32]) -> u32 {
    let r = xs.iter().try_for_each(|&x| if x > 4 { ControlFlow::Break(x) } else { ControlFlow::Continue(()) });
    match r {
        ControlFlow::Break(x) => x,
        ControlFlow::Continue(()) => 0,
    }
}

/// A loop in the closure, and the call in a loop
pub fn nested(rows: &[Vec<u32>], limit: u32) -> Result<u32, usize> {
    let mut total = 0u32;
    for (i, row) in rows.iter().enumerate() {
        row.iter().try_for_each(|&x| {
            let mut j = 0;
            while j < x {
                if total >= limit {
                    return Err(i);
                }
                total += 1;
                j += 1;
            }
            Ok(())
        })?;
    }
    Ok(total)
}

pub fn write(xs: &mut [u32]) -> Result<(), usize> {
    let mut i = 0usize;
    xs.iter_mut().try_for_each(|x| {
        i += 1;
        *x = x.checked_mul(2).ok_or(i)?;
        Ok(())
    })
}

/// This one passes on what `try_for_each` returns
pub fn last(xs: &[u32]) -> Option<()> {
    xs.iter().try_for_each(|&x| (x < 5).then_some(()))
}

/// `?` in a loop in the closure
pub fn products(rows: &[Vec<u32>], out: &mut Vec<u32>) -> Option<()> {
    rows.iter().try_for_each(|row| {
        let mut p = 1u32;
        for &x in row.iter() {
            p = p.checked_mul(x)?;
        }
        out.push(p);
        Some(())
    })
}

/// Rust checks the two indices with borrows of the closure itself
pub fn compare(table: &mut [&mut [u32]], xs: &mut [u32]) -> Result<(), u32> {
    xs.iter_mut().try_for_each(|x| {
        if table[0][1] == *x {
            return Err(*x);
        }
        *x = table[1][0];
        Ok(())
    })
}
