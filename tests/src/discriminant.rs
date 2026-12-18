//@ [!lean] skip
use std::mem::discriminant;

pub enum EmptyEnum {}

#[derive(PartialEq)]
pub enum AlertLevel {
    Warning,
    Fatal,
}

#[derive(PartialEq)]
#[repr(u8)]
pub enum AlertLevelU8 {
    Warning = 1,
    Fatal = 2,
}

// A method on one enum can read the discriminant of another enum.
impl AlertLevel {
    pub fn code(&self) -> u64 {
        let level = match self {
            Self::Warning => AlertLevelU8::Warning,
            Self::Fatal => AlertLevelU8::Fatal,
        };
        level as u64
    }
}
