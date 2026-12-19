pub fn choose(flag: bool, k: u8) -> u8 {
    if flag {
        classify(k)
    } else {
        7
    }
}

fn classify(k: u8) -> u8 {
    match k {
        1 | 3 => 42,
        2 => 72,
        _ => 0,
    }
}

pub fn cycle(mut again: bool) {
    while again {
        again = false;
    }
}

pub fn check(text: &str) -> bool {
    text == "quote: \"\t\n\\é"
}

pub mod other {
    pub fn check() {}
}

pub fn advance(x: u16) -> Option<u16> {
    (x & 0x7fff).checked_add(1)
}

pub fn fields(x: u32) -> (u16, u32, i64) {
    (x as u16, x + 16, -7)
}

pub fn indirect(f: fn(bool) -> bool, x: bool) -> bool {
    f(!x)
}

#[repr(C)]
pub struct Padded {
    pub tag: u8,
    pub word: u32,
}

#[repr(C, packed)]
pub struct Packed {
    pub tag: u8,
    pub word: u32,
}

pub enum NotRecord {
    Empty,
}

pub fn allowed(enabled: bool, owner: bool, busy: bool) -> bool {
    enabled && (owner || !busy)
}

pub fn with_check(enabled: bool, text: &str) -> bool {
    enabled && check(text)
}

pub fn configured<const ENABLED: bool>(ready: bool) -> bool {
    ENABLED && ready
}

pub fn filters(value: Option<u8>) -> Option<u8> {
    value.filter(|x| *x != 7).filter(|x| *x == 42)
}
