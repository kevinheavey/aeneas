//@ [!lean] skip
//@ [lean] subdir=WrappingDivRem
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

pub fn div_rem_i8(x: i8, y: i8) -> (i8, i8) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_i16(x: i16, y: i16) -> (i16, i16) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_i32(x: i32, y: i32) -> (i32, i32) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_i64(x: i64, y: i64) -> (i64, i64) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_i128(x: i128, y: i128) -> (i128, i128) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_isize(x: isize, y: isize) -> (isize, isize) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_u8(x: u8, y: u8) -> (u8, u8) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_u16(x: u16, y: u16) -> (u16, u16) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_u32(x: u32, y: u32) -> (u32, u32) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_u64(x: u64, y: u64) -> (u64, u64) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_u128(x: u128, y: u128) -> (u128, u128) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn div_rem_usize(x: usize, y: usize) -> (usize, usize) {
    (x.wrapping_div(y), x.wrapping_rem(y))
}

pub fn remainder(x: i64, y: i64) -> i64 {
    x.wrapping_rem(y)
}

pub fn unsigned_remainder(x: u64, y: u64) -> u64 {
    x.wrapping_rem(y)
}
