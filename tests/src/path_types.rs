//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! A function over a type which contains a path, but which ignores the path.

use std::path::PathBuf;

pub struct Script {
    pub path: PathBuf,
    pub literal: bool,
}

pub enum Source<'a> {
    Bytes(&'a [u8]),
    Script(Script),
}

pub fn is_literal(source: &Source<'_>) -> bool {
    match source {
        Source::Bytes(_) => false,
        Source::Script(script) => script.literal,
    }
}

#[verify::test]
pub fn bytes() {
    assert!(!is_literal(&Source::Bytes(&[1, 2])));
}
