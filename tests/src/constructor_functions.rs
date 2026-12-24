//@ [!lean] skip
//! Constructors used as functions.

pub struct Wrapper(pub u32);

pub enum Choice {
    One(u32),
    Two,
}

pub fn with_some(x: Option<u32>) -> Option<Option<u32>> {
    x.map(Some)
}

pub fn with_ok(x: Option<u32>) -> Option<Result<u32, u8>> {
    x.map(Ok)
}

pub fn with_err(x: Option<u8>) -> Option<Result<u32, u8>> {
    x.map(Err)
}

pub fn with_struct(x: Option<u32>) -> Option<Wrapper> {
    x.map(Wrapper)
}

pub fn with_variant(x: Option<u32>) -> Option<Choice> {
    x.map(Choice::One)
}
