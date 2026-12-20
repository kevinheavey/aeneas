//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn parse(s: &str, base: u32) -> Result<u64, std::num::ParseIntError> {
    u64::from_str_radix(s, base)
}

pub fn kind(e: &std::num::ParseIntError) -> &std::num::IntErrorKind {
    e.kind()
}

pub fn outcome(s: &str, base: u32) -> u8 {
    use std::num::IntErrorKind;
    match parse(s, base) {
        Ok(_) => 0,
        Err(e) => match kind(&e) {
            IntErrorKind::Empty => 1,
            IntErrorKind::InvalidDigit => 2,
            IntErrorKind::PosOverflow => 3,
            _ => 4,
        },
    }
}

pub fn own(s: &str) -> Box<str> {
    s.into()
}

#[verify::test]
pub fn boxed_str() {
    assert!(&*own("é\0字") == "é\0字");
}

#[verify::test]
pub fn parse_int() {
    assert!(matches!(parse("+101", 2), Ok(5)));
    assert!(matches!(parse("fF", 16), Ok(255)));
    assert!(matches!(parse("Zz", 36), Ok(1295)));
    assert!(matches!(parse("18446744073709551615", 10), Ok(u64::MAX)));
    assert!(outcome("18446744073709551616", 10) == 3);
    assert!(outcome("1844674407370955161X", 10) == 2);
    assert!(outcome("1844674407370955162X", 10) == 2);
    assert!(outcome("18446744073709551616X", 10) == 3);
    assert!(outcome("", 10) == 1);
    assert!(outcome("+", 10) == 2);
    assert!(outcome("-1", 10) == 2);
    assert!(outcome(" 1", 10) == 2);
    assert!(outcome("11 ", 10) == 2);
    assert!(outcome("1_2", 10) == 2);
    assert!(outcome("0x10", 16) == 2);
    assert!(outcome("２", 10) == 2);
}

#[cfg(test)]
#[test]
fn native() {
    boxed_str();
    parse_int();
}

#[cfg(test)]
#[test]
#[should_panic]
fn invalid_radix_before_empty() {
    let _ = parse("", 1);
}
