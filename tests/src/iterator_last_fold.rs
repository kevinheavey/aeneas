//@ [!lean] skip
//@ [lean] known-failure
//@ [lean] aeneas-args=-filter-trait-methods

pub struct Different;

impl Iterator for Different {
    type Item = u8;

    fn next(&mut self) -> Option<u8> {
        None
    }

    fn fold<B, F: FnMut(B, u8) -> B>(self, init: B, mut f: F) -> B {
        f(init, 7)
    }
}

pub fn generic<I: Iterator<Item = u8>>(items: I) -> Option<u8> {
    items.last()
}

pub fn run() -> Option<u8> {
    generic(Different)
}

#[cfg(test)]
#[test]
fn uses_override() {
    assert_eq!(run(), Some(7));
}
