//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::borrow::Borrow;

pub fn copy(text: &str) -> String {
    text.to_owned()
}

pub fn view(text: &String) -> &str {
    text.borrow()
}

pub fn read_copy(text: &str) -> bool {
    let copy = copy(text);
    view(&copy) == text
}

#[verify::test]
pub fn borrowed_text() {
    assert!(read_copy(""));
    assert!(read_copy("hello"));
    assert!(read_copy("a\0b"));
    assert!(read_copy("café • 水 🦀"));
}

#[test]
fn rust_borrow() {
    borrowed_text();
}
