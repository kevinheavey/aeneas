//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Match on an element of a slice or an array, and read the matched value.

pub enum E {
    A(u32),
    B,
}
pub fn first(s: &[E]) -> Option<(u32, usize)> {
    let [E::A(x), rest @ ..] = s else { return None };
    Some((*x, rest.len()))
}
pub fn at(s: &[Option<u32>], i: usize) -> u32 {
    match s[i] {
        Some(x) => x,
        None => 0,
    }
}
pub fn field(s: &[(Option<u32>, u32)], i: usize) -> u32 {
    match s[i].0 {
        Some(x) => x,
        None => s[i].1,
    }
}
pub fn moved(s: &[Option<u32>], t: &[Option<u32>], i: usize) -> u32 {
    let mut j = i;
    let mut u = s;
    match u[j] {
        Some(_) => {
            j = 1;
            match u[j] {
                Some(x) => x,
                None => {
                    u = t;
                    match u[j] {
                        Some(y) => y,
                        None => 1,
                    }
                }
            }
        }
        None => 0,
    }
}
pub fn write(s: &mut [Option<u32>], i: usize) -> u32 {
    match s[i] {
        Some(x) => {
            s[i] = Some(x + 1);
            match s[i] {
                Some(y) => y,
                None => 7,
            }
        }
        None => 0,
    }
}
pub fn two(s: &[Result<u32, u8>]) -> u32 {
    match s {
        [Ok(a), Err(b)] => *a + *b as u32,
        [Err(b), Ok(a), ..] => *a - *b as u32,
        _ => 0,
    }
}
pub fn arr(s: &[Option<u32>; 4], i: usize) -> u32 {
    match s[i] {
        Some(x) => x,
        None => 0,
    }
}
pub fn guard(s: &[Option<u32>], i: usize) -> u32 {
    match s[i] {
        Some(x) if x > 3 => x,
        _ => 0,
    }
}
