//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn decimal(s: &str) -> bool {
    !s.is_empty() && s.bytes().all(|b| b.is_ascii_digit())
}

pub fn hexadecimal(s: &str) -> bool {
    s.bytes().all(|b| b.is_ascii_hexdigit())
}

pub fn characters() -> (char, char, char, char, char) {
    ('🦀', 'é', '\'', '\\', '\n')
}

pub fn read_byte(bytes: &mut std::str::Bytes<'_>) -> Option<u8> {
    bytes.next()
}

#[verify::test]
pub fn byte_operations() {
    assert!(decimal("09"));
    assert!(!decimal(""));
    assert!(!decimal("12f"));
    assert!(hexadecimal("0aAfF9"));
    assert!(!hexadecimal("g"));
    assert!(hexadecimal(""));
    let (prefix, suffix) = "é42".split_at(2);
    assert!(prefix == "é");
    assert!(decimal(suffix));
    assert!("ab".as_bytes()[1] == b'b');
    let (empty, full) = "abc".split_at(0);
    assert!(empty.is_empty() && full == "abc");
    let (full, empty) = "abc".split_at(3);
    assert!(full == "abc" && empty.is_empty());

    let text = "é🦀'\"\\\t\r\n\0f\x08\x7f";
    let bytes = text.as_bytes();
    assert!(bytes[0] == 0xc3);
    assert!(bytes[1] == 0xa9);
    assert!(bytes[2] == 0xf0);
    assert!(bytes[5] == 0x80);
    assert!(bytes[6] == b'\'');
    assert!(bytes[7] == b'"');
    assert!(bytes[8] == b'\\');
    assert!(bytes[9] == 9);
    assert!(bytes[10] == 13);
    assert!(bytes[11] == 10);
    assert!(bytes[12] == 0);
    assert!(bytes[13] == b'f');
    assert!(bytes[14] == 8);
    assert!(bytes[15] == 127);

    let mut bytes = "é\0".bytes();
    assert!(read_byte(&mut bytes).unwrap() == 0xc3);
    assert!(bytes.next().unwrap() == 0xa9);
    assert!(bytes.next().unwrap() == 0);
    assert!(bytes.next().is_none());
    assert!(bytes.next().is_none());

    // Stop on the second byte and resume with the third.
    let mut bytes = "ABCD".bytes();
    let mut first = true;
    assert!(!bytes.all(move |_| {
        let answer = first;
        first = false;
        answer
    }));
    assert!(bytes.next().unwrap() == b'C');
    assert!(bytes.all(|b| b == b'D'));
    assert!(bytes.next().is_none());
}

#[test]
fn native() {
    byte_operations();
}

#[test]
#[should_panic]
fn mid_character_panics() {
    let _ = "é42".split_at(1);
}

#[test]
#[should_panic]
fn past_end_panics() {
    let _ = "é42".split_at(5);
}
