//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn left(s: &str, end: usize) -> Option<&str> {
    s.get(..end)
}

pub fn right(s: &str, start: usize) -> Option<&str> {
    s.get(start..)
}

pub fn parts(s: &str, at: usize) -> (&str, &str) {
    (&s[..at], &s[at..])
}

#[verify::test]
pub fn boundaries() {
    let name = "Aé!";
    assert!(left(name, 0).unwrap().is_empty());
    assert!(right(name, 0).unwrap() == name);
    assert!(left(name, 1).unwrap() == "A");
    assert!(right(name, 1).unwrap() == "é!");
    assert!(left(name, 2).is_none());
    assert!(right(name, 2).is_none());
    assert!(left(name, 4).unwrap() == name);
    assert!(right(name, 4).unwrap().is_empty());
    assert!(left(name, 5).is_none());
    assert!(right(name, 5).is_none());
    let (head, tail) = parts(name, 3);
    assert!(head == "Aé" && tail == "!");
    let (empty, full) = parts("x", 0);
    assert!(empty.is_empty() && full == "x");
    assert!(left("", 0).unwrap().is_empty());
    assert!(right("", 1).is_none());
}

#[test]
fn native_boundaries() {
    boundaries();
}
