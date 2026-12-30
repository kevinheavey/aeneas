fn put(file: &mut [u8], at: usize, value: u8) -> bool {
    if at < file.len() { file[at] = value; true } else { false }
}
pub fn store(file: &mut [u8], field: Option<(usize, u8)>) -> bool {
    field.is_some_and(|(at, value)| put(file, at, value))
}
