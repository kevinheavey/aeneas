pub struct Common<'a> { pub name: &'a [u8], pub size: u64 }
pub struct Symbols<'a> { pub commons: Vec<Common<'a>> }
pub fn f(symbols: &Symbols<'_>, scanned: Vec<Result<Vec<u64>, ()>>) -> Result<Vec<u64>, ()> {
    let mut ranges = Vec::new();
    for object in scanned { ranges.extend(object?); }
    for size in symbols.commons.iter().map(|c| c.size) { ranges.push(size); }
    Ok(ranges)
}
