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

/// Change the payload in place.
pub fn set_first(value: &mut Option<Vec<u8>>, x: u8) -> bool {
    if let Some(bytes) = value.as_deref_mut() {
        if bytes.len() > 0 {
            bytes[0] = x;
            return true;
        }
    }
    false
}

#[verify::test]
pub fn set() {
    let mut x = None;
    assert!(!set_first(&mut x, 7) && x.is_none());
    let mut x = Some(Vec::new());
    assert!(!set_first(&mut x, 7));
    assert!(deref_vec(&x).unwrap().is_empty());
    let mut v = Vec::new();
    v.push(1);
    v.push(2);
    let mut x = Some(v);
    assert!(set_first(&mut x, 7));
    let y = deref_vec(&x).unwrap();
    assert!(y.len() == 2 && y[0] == 7 && y[1] == 2);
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
    set();
}
