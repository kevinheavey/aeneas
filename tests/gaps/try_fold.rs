pub fn f(rows: &[Vec<u8>]) -> Result<usize, String> {
    let n = rows.iter().try_fold(1usize, |size, row| {
        size.checked_add(row.len()).and_then(|size| size.checked_add(1)).ok_or_else(|| String::new())
    })?;
    Ok(n)
}
