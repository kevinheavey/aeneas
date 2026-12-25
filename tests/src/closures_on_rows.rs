//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! Closures which read the rows of a table of mutable borrows, and closures
//! which come from a variable

/// Closures which read rows of a table
pub fn cells(rows: &mut [&mut [u32]], x: u32) -> usize {
    let n = rows.iter().map(|row| row.len()).sum::<usize>();
    if n > 0 {
        rows[0][0] = x;
    }
    n
}
/// With an early exit, a tuple and a closure in the closure
pub fn first(rows: &mut [&mut [u32]], key: u32) -> Option<usize> {
    let i = rows
        .iter()
        .enumerate()
        .position(|(i, row)| row.len() > i && row[i] == key)?;
    for row in rows.iter_mut() {
        if i < row.len() {
            row[i] = 0;
        }
    }
    Some(i)
}
/// The vector of borrows is local: we can't consider them as owned
pub fn local(a: &mut [u32], b: &mut [u32]) -> usize {
    let mut rows = Vec::new();
    rows.push(a);
    rows.push(b);
    rows.iter().map(|row| row.len()).sum()
}

/// The closure comes from a variable
pub fn add(rows: &mut [&mut [u32]], x: u32, early: bool) -> Option<usize> {
    if early {
        return None;
    }
    let shift = |row: &mut &mut [u32]| {
        for i in 0..row.len() {
            if row[i] < 8 {
                row[i] += x;
            }
        }
    };
    let cells = rows.iter().map(|row| row.len()).sum::<usize>();
    rows.iter_mut().for_each(shift);
    Some(cells)
}

pub fn count_until(xs: &mut [u32], calls: &mut u32) -> bool {
    let step = |x: &mut u32| {
        *calls += 1;
        *x += *calls;
        *x > 7
    };
    xs.iter_mut().any(step)
}
