//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::borrow::Cow;

pub fn chosen(entry: &Option<Cow<'_, str>>, target: &str) -> bool {
    entry.as_deref() == Some(target)
}

pub fn equal(s: &String, t: &String, word: &str) -> (bool, bool, bool) {
    (s == t, s == word, s != word)
}

pub fn deref_vec(value: &Option<Vec<u8>>) -> Option<&[u8]> {
    value.as_deref()
}

#[verify::test]
pub fn names() {
    let word = "Δx";
    assert!(chosen(&Some(Cow::Borrowed(word)), word));
    assert!(chosen(&Some(Cow::Owned(word.to_owned())), word));
    assert!(!chosen(&Some(Cow::Owned("".to_owned())), word));
    assert!(chosen(&Some(Cow::Borrowed("")), ""));
    assert!(!chosen(&None, ""));
    let (same, eq, ne) = equal(&word.to_owned(), &word.to_owned(), word);
    assert!(same && eq && !ne);
    let (same, eq, ne) = equal(&word.to_owned(), &"Δy".to_owned(), "Δ");
    assert!(!same && !eq && ne);
    assert!(deref_vec(&None).is_none());
    let x = Some(Vec::new());
    assert!(deref_vec(&x).unwrap().is_empty());
}

#[test]
fn native() {
    names();
}
