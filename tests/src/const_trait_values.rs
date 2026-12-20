//@ [!lean] skip
//@ charon-args=--consts values
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// Charon evaluates these values without translation of an initializer.
// The dictionary must carry the same values as a direct associated read.
pub trait Field {
    const SIZE: usize;
    const SIGNED: bool;
    const LOW: i32;
    const TAG: char;
}

impl Field for u64 {
    const SIZE: usize = std::mem::size_of::<Self>();
    const SIGNED: bool = false;
    const LOW: i32 = -7;
    const TAG: char = 'λ';
}

pub fn read<T: Field>() -> (usize, bool, i32, char) {
    (T::SIZE, T::SIGNED, T::LOW, T::TAG)
}

const BYTES: [u8; 4] = [2, 7, 0, 11];
const MORE: [u8; 4] = [91; 4];

pub fn label() -> &'static str {
    "λ"
}

#[verify::test]
pub fn check() {
    let (size, signed, low, tag) = read::<u64>();
    assert!(size == 8 && !signed && low == -7 && tag == 'λ');
    assert!(size == <u64 as Field>::SIZE);
    assert!(BYTES[1] == 7 && BYTES[3] == 11 && MORE[2] == 91);
    assert!(label().len() == 2);
    assert!("".is_empty() && "a".len() == 1 && "xx".len() == 2);
}

#[test]
fn native() {
    check();
}
