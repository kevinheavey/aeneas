//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// Different exits from a slice iterator can return concrete errors or
// symbolic ones through ?. Keep the shared result live across the
// join and replay exactly the writes preceding each exit.
fn cursor(n: u8) -> Result<u8, &'static str> {
    n.checked_add(1).ok_or("no gap")
}

pub fn place<'a>(
    entries: core::slice::IterMut<'a, (u8, u8)>,
    end: &mut u8,
) -> Result<(), &'static str> {
    for (slot, len) in entries {
        if *len >= 250 {
            return Err("large");
        }
        *slot = cursor(*end)?;
        *end = slot.checked_add(*len).ok_or("full")?;
    }
    Ok(())
}

pub fn run(entries: &mut [(u8, u8)], start: u8) -> (u8, usize) {
    let mut end = start;
    let error_len = match place(entries.iter_mut(), &mut end) {
        Ok(()) => 0,
        Err(reason) => reason.len(),
    };
    (end, error_len)
}

#[verify::test]
pub fn check() {
    let mut a = [(0, 1), (0, 10), (0, 5)];
    let (end, len) = run(&mut a, 250);
    assert!(len == 4 && end == 252);
    assert!(a[0].0 == 251 && a[1].0 == 253 && a[2].0 == 0);
    let (end, len) = run(&mut a, 0);
    assert!(len == 0 && end == 19);
    assert!(a[0].0 == 1 && a[1].0 == 3 && a[2].0 == 14);
    let (end, len) = run(&mut a, 255);
    assert!(len == 6 && end == 255 && a[0].0 == 1);
    a[0].1 = 255;
    let (end, len) = run(&mut a, 3);
    assert!(len == 5 && end == 3 && a[0].0 == 1);
}

#[test]
fn native() {
    check();
}
