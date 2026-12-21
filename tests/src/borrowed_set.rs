//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

use std::collections::HashSet;

pub fn matches(names: &HashSet<String>, key: &str) -> bool {
    names.contains(key)
}

#[test]
fn lookup() {
    let mut names = HashSet::new();
    assert!(!matches(&names, "section"));
    names.insert("section".to_owned());
    names.insert("Δ".to_owned());
    assert!(matches(&names, "section"));
    assert!(matches(&names, "Δ"));
    assert!(!matches(&names, "δ"));
    assert!(!matches(&names, ""));
}
