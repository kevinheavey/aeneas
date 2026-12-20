//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

pub fn insert(slot: &mut Option<usize>, word: u32) -> Option<usize> {
    let index = usize::try_from(word).ok()?;
    slot.replace(index)
}

#[verify::test]
pub fn check() {
    let mut slot = None;
    assert!(insert(&mut slot, u32::MAX).is_none());
    assert!(matches!(insert(&mut slot, 0), Some(4_294_967_295)));
    assert!(matches!(slot, Some(0)));
    assert!(None::<u8> < Some(0));
    assert!(Some(1_u8) <= Some(1));
    assert!(Some(2_u8) > Some(1));
    assert!(Some(2_u8) >= None);
    assert!(None::<u8> <= None);
}

#[test]
fn native() {
    check();
}
