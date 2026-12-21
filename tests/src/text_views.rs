//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::ops::Deref;

pub fn pair(text: &str) -> Option<(&str, &str)> {
    text.strip_prefix("é").map(|suffix| ("é", suffix))
}

pub fn tail(text: &str) -> Option<&str> {
    text.strip_prefix("first:")
        .or_else(|| text.strip_prefix("second:"))
}

pub fn generic<T: Clone>(s: &T) -> T {
    s.clone()
}

pub fn view<Text: Deref<Target = str>>(s: &Text) -> &str {
    s
}

pub fn bump(values: &mut Vec<u32>, limit: u32) {
    for x in values {
        if *x == limit {
            return;
        }
        *x += 1;
    }
}

#[verify::test]
pub fn test_views() {
    let Some((key, value)) = pair("é水") else {
        panic!()
    };
    assert!(key == "é");
    assert!(value == "水");
    assert!(pair("").is_none());
    assert!(tail("third:abc").is_none());
    let s = "second:abc".to_owned();
    let c = s.clone();
    let mut a = generic(&c);
    assert!(view(&a) == "second:abc");
    let Some(suffix) = tail(&c) else { panic!() };
    assert!(suffix == "abc");
    a.clone_from(&"first:".to_owned());
    let Some(empty) = tail(&a) else { panic!() };
    assert!(empty == "");
}

#[verify::test]
pub fn test_writeback() {
    let mut xs = Vec::new();
    bump(&mut xs, 0);
    xs.push(4);
    xs.push(1);
    xs.push(7);
    bump(&mut xs, 1);
    assert!(xs[0] == 5);
    assert!(xs[1] == 1);
    assert!(xs[2] == 7);
    bump(&mut xs, 0);
    assert!(xs[0] == 6);
    assert!(xs[1] == 2);
    assert!(xs[2] == 8);
}

#[test]
fn rust_views() {
    test_views();
    test_writeback();
}
