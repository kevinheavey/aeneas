pub fn i1<'a>(xs: &[u32], a: &'a [u8], group: &mut Vec<&'a [u8]>) -> Result<Vec<bool>, u32> {
    xs.iter().map(|&x| { group.push(a); Ok(x > 3) }).collect()
}
