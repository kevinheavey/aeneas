//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

mod window {
    pub fn contains(x: u64) -> bool {
        x < 64
    }
}

// Both the original name and the first suffix are taken.
pub fn fits(window1: u64, window: u64) -> bool {
    window1 == 0 && window::contains(window)
}

#[verify::test]
pub fn check_fits() {
    assert!(fits(0, 63));
    assert!(!fits(0, 64));
}
