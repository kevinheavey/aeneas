pub fn wrap<T>(x: Option<T>) -> Result<T, u32> { x.ok_or(3) }
pub fn foreign(file: &mut [u8], at: Option<usize>) -> Result<(), u32> {
    let at = wrap(at)?;
    let part = wrap(file.get_mut(at))?;
    *part = 1;
    Ok(())
}
