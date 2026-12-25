//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
//! Casts between characters and integers

pub fn digit(bytes: &[u8], at: usize) -> Option<u32> {
    bytes.get(at).and_then(|byte| (*byte as char).to_digit(16))
}

pub fn code(c: char) -> u32 {
    c as u32
}

/// This drops the upper bits
pub fn low(c: char) -> (u8, i8) {
    (c as u8, c as i8)
}

pub fn shifted(b: u8) -> char {
    (b ^ 0x80) as char
}
