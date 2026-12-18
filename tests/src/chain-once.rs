//@ [!lean] skip
//@ [lean] subdir=ChainOnce
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

pub fn prepend(head: u32, rest: &[u32]) -> u32 {
    let mut result = 0;
    for &word in core::iter::once(&head).chain(rest.iter()) {
        result = result * 10 + word;
    }
    result
}

#[verify::test]
pub fn checks() {
    assert!(prepend(3, &[]) == 3);
    assert!(prepend(3, &[7, 5]) == 375);
    let mut pair = core::iter::once(5u8).chain(core::iter::once(9u8));
    assert!(pair.next().unwrap() == 5);
    assert!(pair.next().unwrap() == 9);
    assert!(pair.next().is_none());
    assert!(pair.next().is_none());
}
