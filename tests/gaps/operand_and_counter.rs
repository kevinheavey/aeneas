pub fn t3<'a>(joined: &'a [u8], n: &mut u32, a: bool) -> usize {
    let mut operand = || { *n += 1; joined };
    let value = operand();
    let f = if a { 1 } else { 2 };
    f + value.len()
}
