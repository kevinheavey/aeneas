//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

// The boolean result cannot tell Lean which Option was inspected.
// Aeneas can also introduce this expression by simplifying a match.
pub fn absent<T>() -> bool {
    Option::<T>::None.is_some()
}

pub fn ready<T>(value: Option<T>, other: bool) -> bool {
    let candidate = match value {
        Some(x) => Some(x),
        None => None,
    };
    other || candidate.is_some()
}

#[verify::test]
pub fn check() {
    assert!(!absent::<u8>());
    assert!(!ready(None::<u64>, false));
    assert!(ready(Some(1_u64), false));
    assert!(ready(None::<u64>, true));
}

#[test]
fn native() {
    check();
}
