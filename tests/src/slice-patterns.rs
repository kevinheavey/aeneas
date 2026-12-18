//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

pub fn group(name: &[u8]) -> u8 {
    match name {
        b".init" | b".fini" => 1,
        b".text" => 2,
        n if n.starts_with(b".data.") => 3,
        _ => 0,
    }
}

pub fn top_bit(value: u64) -> u32 {
    value.ilog2()
}

#[verify::test]
pub fn patterns() {
    assert!(group(b".init") == 1);
    assert!(group(b".fini") == 1);
    assert!(group(b".text") == 2);
    assert!(group(b".data.rel.ro") == 3);
    assert!(group(b".data") == 0);
    assert!(group(b".fink") == 0);
    assert!(group(b"") == 0);
    assert!(group(b".text\0") == 0);
    assert!(top_bit(1) == 0);
    assert!(top_bit(7) == 2);
    assert!(top_bit(8) == 3);
    assert!(top_bit(u64::MAX) == 63);
}
