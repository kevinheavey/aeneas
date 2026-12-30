fn next(n: u32) -> bool { n > 3 }
pub fn all(ns: &[u32], seen: &mut [bool; 4]) -> u32 {
    let mut count = 0;
    for &n in ns {
        let plain = if next(n) { false } else {
            let v = *{ let s = &mut seen[(n % 4) as usize]; *s = !*s; s };
            !v
        };
        if plain { count += 1 }
    }
    count
}
