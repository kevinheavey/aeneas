//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// The receiver is reserved across each branch. It can still be read before
// the call, and the call must activate the original mutable borrow.
pub fn append(v: &mut Vec<usize>, use_len: bool) {
    v.push(if use_len { v.len() } else { 9 });
}

pub fn encode(v: &mut Vec<u8>, last: bool) {
    v.extend_from_slice(&(if last { 0u32 } else { 16 }).to_le_bytes());
}

#[verify::test]
pub fn checks() {
    let mut v = Vec::new();
    append(&mut v, false);
    append(&mut v, true);
    assert!(v[0] == 9 && v[1] == 1);
    let mut bytes = Vec::new();
    encode(&mut bytes, false);
    encode(&mut bytes, true);
    assert!(bytes.len() == 8 && bytes[0] == 16 && bytes[4] == 0);
}
