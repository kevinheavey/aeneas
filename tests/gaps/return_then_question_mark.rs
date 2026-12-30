pub struct Header<'a> { strings: &'a [u32] }
fn total(rows: &[u32]) -> Result<u32, u32> { Ok(0) }
pub fn root(header: &Header<'_>, rows: &[u32]) -> Result<u32, u32> {
    for &i in rows { if i == 7 { return Err(0); } }
    let sum = total(header.strings)?;
    Ok(sum)
}
