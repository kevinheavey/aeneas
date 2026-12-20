//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// rustc may use the metadata read directly as a comparison operand.
pub fn dimensions(records: &[[u8; 4]]) -> Option<(u8, u8, usize)> {
    let [first, second, rest @ ..] = records else {
        return None;
    };
    Some((first[0], second[1], rest.len()))
}

pub fn split(bytes: &[u8]) -> Option<(usize, u8)> {
    let [_, middle @ .., last] = bytes else {
        return None;
    };
    Some((middle.len(), *last))
}

#[verify::test]
pub fn check() {
    let a = [5, 1, 2, 3];
    let b = [0, 7, 1, 2];
    assert!(dimensions(&[]).is_none());
    assert!(dimensions(&[a]).is_none());
    assert!(matches!(dimensions(&[a, b]), Some((5, 7, 0))));
    assert!(matches!(dimensions(&[b, a, b, a]), Some((0, 1, 2))));
    assert!(split(&[1]).is_none());
    assert!(matches!(split(&[3, 4]), Some((0, 4))));
    assert!(matches!(split(&[3, 4, 5, 6]), Some((2, 6))));
}

#[test]
fn native() {
    check();
}
