fn put<const A: bool>(x: &mut [u8], y: u8) -> u8 { if A && x.len() > 0 { x[0] = y; } y }
pub fn f(x: &mut [u8], a: bool) -> u8 {
    let g = if a { put::<true> } else { put::<false> };
    g(x, 7)
}
