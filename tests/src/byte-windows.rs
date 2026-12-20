//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

pub fn boundaries(bytes: &[u8]) -> Option<(u8, u8, u8)> {
    let (front, tail) = bytes.split_first_chunk::<2>()?;
    let middle = tail.first_chunk::<1>()?;
    let end = bytes.last_chunk::<2>()?;
    Some((front[1].to_ascii_lowercase(), middle[0], end[1]))
}

pub fn search(bytes: &[u8], key: u8) -> (Option<usize>, Option<u8>) {
    let mut iter = bytes.iter();
    let found = iter.position(|b| *b == key);
    (found, iter.next().copied())
}

// Use explicit and native endianness together. They share a model on
// little-endian targets and have different semantics on big-endian ones.
pub fn native(bytes: [u8; 4]) -> (u32, u32) {
    (u32::from_ne_bytes(bytes), u32::from_le_bytes(bytes))
}

pub fn round_trip(n: i64) -> i64 {
    i64::from_ne_bytes(n.to_ne_bytes())
}

// Each pair must select the same operation, even with swap_bytes in scope.
pub fn byte_order(x: u64) -> (u64, u64, u64, u64, u64) {
    (
        u64::from_le(x),
        x.to_le(),
        u64::from_be(x),
        x.to_be(),
        x.swap_bytes(),
    )
}

pub fn signed(x: i64) -> (i64, i64, i64) {
    (i64::from_le(x), i64::from_be(x), x.wrapping_neg())
}

#[cfg(target_pointer_width = "64")]
pub fn wide() -> (usize, isize) {
    (0xf1357aea2e62a9c5usize, -0x123456789isize)
}

#[verify::test]
pub fn checks() {
    assert!([0u8; 0].first_chunk::<0>().is_some());
    assert!([0u8; 0].last_chunk::<0>().is_some());
    assert!(boundaries(&[1, 65]).is_none());
    let (a, b, c) = boundaries(&[1, 65, 2, 3]).unwrap();
    assert!(a == 97 && b == 2 && c == 3);
    let (a, b) = search(&[9, 4, 7, 4], 4);
    assert!(a.unwrap() == 1 && b.unwrap() == 7);
    let (a, b) = search(&[1, 3, 5], 4);
    assert!(a.is_none() && b.is_none());
    let (host, le) = native([1, 2, 3, 4]);
    assert!(le == 0x04030201);
    #[cfg(target_endian = "little")]
    assert!(host == le);
    #[cfg(target_endian = "big")]
    assert!(host == 0x01020304);
    assert!(round_trip(-99) == -99);

    let (a, b, c, d, swapped) = byte_order(0x0102030405060708);
    assert!(swapped == 0x0807060504030201 && a == b && c == d);
    #[cfg(target_endian = "little")]
    assert!(a == 0x0102030405060708 && c == swapped);
    #[cfg(target_endian = "big")]
    assert!(a == swapped && c == 0x0102030405060708);
    let (little, big, negated) = signed(i64::MIN);
    assert!(negated == i64::MIN);
    #[cfg(target_endian = "little")]
    assert!(little == i64::MIN && big == 128);
    #[cfg(target_endian = "big")]
    assert!(little == 128 && big == i64::MIN);
    assert!(signed(-17).2 == 17);
}

#[test]
fn native_checks() {
    checks()
}
