pub fn run<'l>(xs: &'l [u8], n: usize) -> Option<Vec<&'l [u8]>> {
    let mut names: Vec<&'l [u8]> = Vec::new();
    let mut warn: Vec<&'l [u8]> = Vec::new();
    let mut i = 0;
    while i < n { i += 1; if i == 7 { return None; } names.push(xs); warn.push(xs); }
    Some(names)
}
