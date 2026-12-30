pub fn weak<'a>(names: &[&'a str], a: bool, b: bool) -> usize {
    let mut weak: Vec<(&'a str, &'a str)> = Vec::new();
    for &name in names {
        if a {
            weak.push((name, name));
        }
        if b {
            weak.push((name, name));
        }
    }
    weak.len()
}
