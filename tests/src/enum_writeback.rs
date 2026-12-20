//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

// Writeback at a loop join must preserve the selected constructor, even
// though a fieldless variant has no children carrying loan projections.
#[derive(Clone, Copy)]
pub enum Kind {
    Plain,
    Space,
    Syntax,
}

pub const fn classify(space: usize) -> [Kind; 4] {
    let mut table = [Kind::Plain; 4];
    let mut i = 0;
    while i < table.len() {
        if i == space {
            table[i] = Kind::Space;
        } else if i == 2 {
            table[i] = Kind::Syntax;
        }
        i += 1;
    }
    table
}

#[verify::test]
pub fn check_table() {
    let table = classify(1);
    assert!(matches!(table[0], Kind::Plain));
    assert!(matches!(table[1], Kind::Space));
    assert!(matches!(table[2], Kind::Syntax));
    assert!(matches!(table[3], Kind::Plain));
}

#[test]
fn native() {
    check_table();
}
