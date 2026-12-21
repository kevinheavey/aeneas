//@ [!lean] skip
//@ [lean] known-failure
//@ [lean] aeneas-args=-filter-trait-methods

pub struct Different;

impl Iterator for Different {
    type Item = u8;

    fn next(&mut self) -> Option<u8> {
        None
    }

    fn any<P: FnMut(u8) -> bool>(&mut self, _f: P) -> bool {
        true
    }
}

pub fn search<I: Iterator<Item = u8>>(mut i: I) -> bool {
    i.any(|_| false)
}

pub fn run() -> bool {
    search(Different)
}

#[test]
fn rust_override() {
    assert!(run());
}
