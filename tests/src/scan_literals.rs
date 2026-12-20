//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// A promoted &&str outside the loop and a promoted &&[u8; 3] inside it.
// Only the selected rows count. An empty suffix is a valid non-match.
pub fn scan(section: &str, bytes: &[u8], calls: &mut u8) -> Result<(), u8> {
    if section == "attributes" {
        for pos in 0..bytes.len() {
            let tail = bytes.get(pos..).ok_or(8_u8)?;
            if let Some([flag, ..]) = tail.strip_prefix(b"#") {
                if flag & 4 == 0 {
                    return Err(9);
                }
                *calls = calls.wrapping_add(1);
            }
            if tail == b"end" {
                break;
            }
        }
    }
    Ok(())
}

#[verify::test]
pub fn check() {
    let mut n = 0_u8;
    assert!(scan("else", b"#\0", &mut n).is_ok());
    assert!(scan("attributes", b"#d#e#", &mut n).is_ok());
    assert!(n == 2);
    assert!(matches!(scan("attributes", b"#a", &mut n), Err(9)));
    assert!(n == 2);
    assert!(matches!(scan("attributes", b"#f#\0", &mut n), Err(9)));
    assert!(n == 3);
    assert!(scan("attributes", b"#gend", &mut n).is_ok());
    assert!(n == 4);
}

#[test]
fn native() {
    check();
}
