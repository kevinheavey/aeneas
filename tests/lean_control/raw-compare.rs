#![feature(core_intrinsics)]
#![allow(internal_features)]

pub fn matches(value: &[u8]) -> bool {
    matches!(value, b".init" | b".fini")
}

pub fn order(left: &[u8], right: &[u8]) -> i32 {
    if left.len() < 3 || right.len() < 3 {
        return 0;
    }
    // Both pointers are valid for the requested three bytes.
    unsafe { core::intrinsics::compare_bytes(left.as_ptr(), right.as_ptr(), 3) }
}
