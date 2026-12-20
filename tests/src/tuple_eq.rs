//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn same(a: (&[u8], u32, u64, u64, u64), b: (&[u8], u32, u64, u64, u64)) -> bool {
    a == b
}

pub struct Last(pub u8);

impl PartialEq for Last {
    fn eq(&self, other: &Self) -> bool {
        assert!(self.0 != 255);
        self.0 == other.0
    }
}

pub fn short(x: u8, y: u8, last: u8) -> bool {
    (x, 2_u8, 3_u8, 4_u8, Last(last)) == (y, 2_u8, 3_u8, 4_u8, Last(5_u8))
}

#[verify::test]
pub fn check() {
    let a: (&[u8], _, _, _, _) = (&[1, 2], 7, 8, 9, 10);
    assert!(same(a, (&[1, 2], 7, 8, 9, 10)));
    assert!(!same(a, (&[1], 7, 8, 9, 10)));
    assert!(!same(a, (&[1, 2], 7, 8, 9, 11)));
    assert!(!short(0, 1, 255));
    assert!(!short(1, 1, 6));
    assert!(short(1, 1, 5));
}

#[test]
fn native() {
    check();
}
