//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// Several arms finish at a shared Ok constructor. A failed lookup must
// skip that constructor and still return all earlier counter updates.
pub fn scan(active: bool, bytes: &[u8], count: &mut u8) -> Result<(), u8> {
    if active && !bytes.is_empty() {
        for index in 0..bytes[0] {
            let byte = bytes.get(1 + index as usize).ok_or(17_u8)?;
            if *byte == 0 {
                break;
            }
            *count = count.wrapping_add(*byte);
        }
    }
    Ok(())
}

#[verify::test]
pub fn check() {
    let mut n = 0_u8;
    assert!(scan(false, &[1], &mut n).is_ok());
    assert!(scan(true, &[], &mut n).is_ok());
    assert!(matches!(scan(true, &[2, 9], &mut n), Err(17)));
    assert!(n == 9);
    assert!(scan(true, &[3, 7, 0], &mut n).is_ok());
    assert!(n == 16);
    assert!(scan(true, &[2, 11, 230], &mut n).is_ok());
    assert!(n == 1);
}

#[test]
fn native() {
    check();
}
