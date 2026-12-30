pub struct E(u8);
#[cold]
fn bad(x: u8) -> E { E(x) }
fn end(k: u16, rows: &[u64]) -> Option<Vec<u8>> { if rows.len() > k as usize { None } else { Some(Vec::new()) } }
pub fn f(xs: &[u64], n: usize) -> Result<Vec<u8>, E> {
    let n = u16::try_from(n).map_err(|_| bad(0))?;
    for x in xs { x.checked_add(1).ok_or_else(|| bad(1))?; }
    for &x in xs {
        if x == 0 { continue; }
        if x < 5 { return Err(bad(2)); }
    }
    let mut rows = Vec::new();
    for x in xs {
        if *x > 9 { return Err(bad(3)); }
        rows.push(*x);
    }
    end(n, &rows).ok_or_else(|| bad(4))
}
