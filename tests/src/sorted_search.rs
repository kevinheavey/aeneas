//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn lookup(words: &[&str], key: &str) -> Result<usize, usize> {
    words.binary_search_by(|word| (*word).cmp(key))
}

// For three elements the pinned core can compare index one three times.
// Each call must receive the closure returned by the previous one.
pub fn repeated(words: &[&str]) -> Result<usize, usize> {
    use std::cmp::Ordering::*;
    let mut visits = 0;
    words.binary_search_by(move |word| {
        assert!(*word == "b");
        visits += 1;
        match visits {
            1 => Greater,
            2 => Less,
            3 => Equal,
            _ => panic!(),
        }
    })
}

#[verify::test]
pub fn boundaries() {
    let words = &["a", "b", "b", "é", "字"];
    assert!(matches!(lookup(&[], ""), Err(0)));
    assert!(matches!(lookup(words, ""), Err(0)));
    assert!(matches!(lookup(words, "a"), Ok(0)));
    assert!(matches!(lookup(words, "a\0"), Err(1)));
    assert!(matches!(lookup(words, "b"), Ok(2)));
    assert!(matches!(lookup(words, "e\u{301}"), Err(3)));
    assert!(matches!(lookup(words, "é"), Ok(3)));
    assert!(matches!(lookup(words, "字"), Ok(4)));
    assert!(matches!(lookup(words, "🦀"), Err(5)));
    assert!(matches!(repeated(&["a", "b", "c"]), Ok(1)));
}

#[cfg(test)]
#[test]
fn native() {
    boundaries();
}

#[cfg(test)]
#[test]
#[should_panic]
fn propagates_panic() {
    let _ = repeated(&["a"]);
}
