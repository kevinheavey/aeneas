//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

const LABEL: &str = "data.room";
const HEADER: usize = 7 + LABEL.len();

pub fn width(s: &str) -> usize {
    s.len()
}

#[verify::test]
pub fn check() {
    assert!(HEADER == 16);
    assert!(width("") == 0);
    assert!(width("é42") == 4);
    assert!(width("a\0b") == 3);
    assert!(width("a🌳b") == 6);
}

#[test]
fn native() {
    check();
}
