//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! A loop borrows a local value, and one of its exits leaves the function,
//! which drops this value. The other exit still has it.

pub fn check(x: u64) -> Result<u64, ()> {
    if x > 3 { Err(()) } else { Ok(x + 1) }
}

pub fn update_all(mut rows: Vec<(u64, u64)>) -> Result<Vec<(u64, u64)>, ()> {
    for row in &mut rows {
        let value = check(row.0)?;
        row.1 = value;
    }
    Ok(rows)
}

pub fn sum_and_update(mut rows: Vec<(u64, u64)>, limit: u64) -> Result<(Vec<(u64, u64)>, u64), ()> {
    let mut most = 0;
    for row in &mut rows {
        most = if row.0 > most { row.0 } else { most };
        if row.0 > limit {
            return Err(());
        }
        if row.1 != 0 {
            row.1 = check(row.0)?;
        }
    }
    Ok((rows, most))
}

/// The value is moved into the result in one exit
pub fn stop_at(mut rows: Vec<u64>, stop: u64) -> Option<Vec<u64>> {
    for row in &mut rows {
        if *row == stop {
            return None;
        }
        *row = 0;
    }
    Some(rows)
}
