pub struct Prepared<'a> { pub name: &'a [u8], pub spans: Vec<u64>, pub common: Option<u64> }
pub fn check(a: u64) -> Result<usize, ()> { if a > 5 { Err(()) } else { Ok(a as usize) } }
pub fn f(file: &mut [u8], scanned: Vec<Result<Vec<u64>, ()>>, prepared: &Prepared<'_>) -> Result<(), ()> {
    for object in scanned { for at in object? { file[check(at)?] = 0; } }
    if let Some(out) = prepared.common {
        for &at in prepared.spans.iter() { file[check(at + out)?] = 0; }
    }
    Ok(())
}
