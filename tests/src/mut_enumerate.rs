//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn update(xs: &mut [u8], limit: usize) -> Result<(), u8> {
    let window = xs.get_mut(1..limit).ok_or_else(|| 9_u8)?;
    for (n, slot) in window.iter_mut().enumerate() {
        if n == 3 {
            break;
        }
        *slot = slot.wrapping_add(n as u8 + 1);
    }
    Ok(())
}

pub fn pairs(xs: &mut [u8]) {
    for (i, pair) in xs.as_chunks_mut::<2>().0.iter_mut().enumerate() {
        let old = pair[0];
        pair.copy_from_slice(&[old, i as u8]);
    }
}

pub fn read(xs: &[u8]) -> usize {
    let mut total = 0;
    for (index, value) in xs.iter().enumerate() {
        total += index * usize::from(*value);
    }
    total
}

#[verify::test]
pub fn check() {
    let mut xs = [7, 10, 20, 30, 40];
    assert!(update(&mut xs, 1).is_ok());
    assert!(matches!(update(&mut xs, 6), Err(9)));
    assert!(xs[0] == 7 && xs[1] == 10);
    assert!(update(&mut xs, 5).is_ok());
    assert!(xs[0] == 7 && xs[1] == 11 && xs[2] == 22 && xs[3] == 33 && xs[4] == 40);
    pairs(&mut xs);
    assert!(xs[0] == 7 && xs[1] == 0 && xs[2] == 22 && xs[3] == 1 && xs[4] == 40);
    assert!(read(&xs) == 207);
}

#[test]
fn native() {
    check();
}
