//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

// The first column occupies the least significant bits. Keep nonzero
// fields on both sides of the 64-bit and 128-bit boundaries.
type Row = (u8, u16, u32, u64, u128);

const ROWS: &[Row] = &[
    (
        255,
        65535,
        4294967295,
        18446744073709551615,
        340282366920938463463374607431768211455,
    ),
    (0, 1, 0, 0, 1),
    (2, 0, 3, 0, 0),
    (3, 4, 5, 6, 7),
    (4, 1, 1, 1, 1),
    (5, 2, 2, 2, 2),
    (6, 3, 3, 3, 3),
    (7, 4, 4, 4, 4),
    (8, 5, 5, 5, 5),
    (9, 6, 6, 6, 6),
    (10, 7, 7, 7, 7),
    (11, 8, 8, 8, 8),
    (12, 9, 9, 9, 9),
    (13, 10, 10, 10, 10),
    (14, 11, 11, 11, 11),
    (15, 12, 12, 12, 12),
    (16, 13, 13, 13, 13),
    (17, 14, 14, 14, 14),
    (18, 15, 15, 15, 15),
    (19, 16, 16, 16, 16),
    (20, 17, 17, 17, 17),
    (21, 18, 18, 18, 18),
    (22, 19, 19, 19, 19),
    (23, 20, 20, 20, 20),
    (24, 21, 21, 21, 21),
    (25, 22, 22, 22, 22),
    (26, 23, 23, 23, 23),
    (27, 24, 24, 24, 24),
    (28, 25, 25, 25, 25),
    (29, 26, 26, 26, 26),
    (30, 27, 27, 27, 27),
    (0, 0, 0, 0, 0),
];

const MIXED: &[(u16, i8, usize, bool)] = &[(3, -5, 9, true), (7, 11, 0, false)];

#[verify::test]
pub fn check() {
    assert!(ROWS.len() == 32);
    assert!(ROWS[0].0 == 255);
    assert!(ROWS[0].1 == 65535);
    assert!(ROWS[0].2 == 4294967295);
    assert!(ROWS[0].3 == 18446744073709551615);
    assert!(ROWS[0].4 == 340282366920938463463374607431768211455);
    assert!(ROWS[1].0 == 0);
    assert!(ROWS[1].1 == 1);
    assert!(ROWS[1].2 == 0);
    assert!(ROWS[1].3 == 0);
    assert!(ROWS[1].4 == 1);
    assert!(ROWS[3].3 == 6);
    assert!(ROWS[17].0 == 17);
    assert!(ROWS[31].4 == 0);
    assert!(MIXED[0].1 == -5);
    assert!(MIXED[1].2 == 0);
    assert!(!MIXED[1].3);
}

#[test]
fn native() {
    check();
}
