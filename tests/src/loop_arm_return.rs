//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn select(indices: Option<[u8; 2]>, raw: &[u8]) -> Result<u8, u8> {
    let mut sum = 1_u8;
    for i in indices.ok_or(11_u8)? {
        let value = raw.get(i as usize).ok_or(12_u8)?;
        if *value == i {
            return Err(13);
        }
        sum = sum.wrapping_add(*value);
    }
    Ok(sum)
}

pub fn check_runs(
    spans: Option<[core::ops::Range<usize>; 2]>,
    old: &[u8],
    new: &[u8],
) -> Result<(), u8> {
    for span in spans.ok_or(1_u8)? {
        let bytes = old.get(span.clone()).ok_or(2_u8)?;
        if new.get(span) != Some(bytes) {
            return Err(3);
        }
    }
    Ok(())
}

#[verify::test]
pub fn check() {
    let xs = [1, 4, 2];
    assert!(matches!(select(None, &xs), Err(11)));
    assert!(matches!(select(Some([0, 3]), &xs), Err(12)));
    assert!(matches!(select(Some([2, 3]), &xs), Err(13)));
    assert!(matches!(select(Some([1, 0]), &xs), Ok(6)));
    assert!(matches!(
        check_runs(Some([0..1, 2..3]), &xs, &[1, 3, 2]),
        Ok(())
    ));
    assert!(matches!(
        check_runs(Some([0..1, 2..3]), &xs, &[1, 4, 7]),
        Err(3)
    ));
    assert!(matches!(check_runs(Some([0..0, 1..4]), &xs, &[]), Err(2)));
}

#[test]
fn native() {
    check();
}
