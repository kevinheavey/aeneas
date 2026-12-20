//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn byte_count(pages: u64, page_size: u64) -> u64 {
    pages.saturating_mul(page_size)
}

pub fn scale(n: i64, k: i64) -> i64 {
    n.saturating_mul(k)
}

#[verify::test]
pub fn check() {
    assert!(byte_count(1 << 48, 65536) == u64::MAX);
    assert!(byte_count(1 << 47, 65536) == 1 << 63);
    assert!(byte_count(u64::MAX, 0) == 0);
    assert!(scale(i64::MIN, -1) == i64::MAX);
    assert!(scale(i64::MIN, 2) == i64::MIN);
    assert!(scale(7, -6) == -42);
    assert!(255u8.saturating_mul(2) == u8::MAX);
    assert!(256u16.saturating_mul(256) == u16::MAX);
    assert!(u32::MAX.saturating_mul(1) == u32::MAX);
    assert!(u128::MAX.saturating_mul(17) == u128::MAX);
    assert!(30usize.saturating_mul(14) == 420);
    assert!((-64i8).saturating_mul(3) == i8::MIN);
    assert!((-256i16).saturating_mul(-256) == i16::MAX);
    assert!(i32::MAX.saturating_mul(-1) == -i32::MAX);
    assert!(i128::MIN.saturating_mul(-1) == i128::MAX);
    assert!((-7isize).saturating_mul(50) == -350);
}

#[test]
fn native() {
    check();
}
