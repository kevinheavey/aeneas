//@ [!lean] skip
//! The addresses of pointers are unspecified
pub fn offset(a: &[u8], b: &[u8]) -> usize {
    b.as_ptr() as usize - a.as_ptr() as usize
}
pub fn address(p: *const (u32, bool)) -> usize {
    p as usize
}
