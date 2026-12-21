//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

// Both non-ASCII characters cross a 64-byte chunk boundary if the
// extractor splits by raw bytes. Escapes count as the bytes they denote.
pub const LONG: &str = "012345678901234567890123456789012345678901234567890123456789012🦀abcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefgh字é\0\"\\\r\n\t終";

#[verify::test]
pub fn chunks() {
    let (digits, rest) = LONG.split_at(63);
    assert!(digits == "012345678901234567890123456789012345678901234567890123456789012");
    let (middle, tail) = rest.split_at(62);
    assert!(middle == "🦀abcdefghijabcdefghijabcdefghijabcdefghijabcdefghijabcdefgh");
    assert!(tail == "字é\0\"\\\r\n\t終");
}

#[test]
fn native() {
    chunks();
}
