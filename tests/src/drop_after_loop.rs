//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

// Charon shares the cleanup of the outer allocation across the
// match arms. Exhaustion moves both vectors out. Failure must
// return without rebuilding the success value from dropped locals.
pub fn packet(input: &[u8], indices: &[u8]) -> Option<(Vec<u8>, Vec<u8>)> {
    let prefix = input.get(..2)?.to_vec();
    let payload = input.get(3..)?;
    let mut selected = Vec::new();
    for &index in indices {
        let value = *payload.get(index as usize)?;
        if value == 0 {
            return None;
        }
        selected.push(value);
    }
    Some((prefix, selected))
}

#[verify::test]
pub fn check() {
    let bytes = [7, 8, 9, 1, 2, 0];
    assert!(packet(&[7], &[]).is_none());
    assert!(packet(&[7, 8], &[0]).is_none());
    assert!(packet(&bytes, &[1, 2]).is_none());
    assert!(packet(&bytes, &[0, 3]).is_none());
    let (prefix, selected) = packet(&bytes, &[1, 0]).unwrap();
    assert!(prefix[0] == 7 && prefix[1] == 8);
    assert!(selected[0] == 2 && selected[1] == 1);
}

#[test]
fn native() {
    check();
}
