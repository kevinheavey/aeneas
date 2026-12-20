//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn bytes(words: &[u16]) -> Vec<u8> {
    words.iter().flat_map(|w| w.to_le_bytes()).collect()
}

#[verify::test]
pub fn order() {
    let v = bytes(&[0xabcd, 0x1234]);
    assert!(v.len() == 4);
    assert!(v[0] == 0xcd && v[1] == 0xab && v[2] == 0x34 && v[3] == 0x12);
    assert!(bytes(&[]).is_empty());
}

#[verify::test]
pub fn skip_empty() {
    let mut iter = [1_u8, 2].into_iter().flat_map(|_| [0_u8; 0]);
    assert!(iter.next().is_none());
    assert!(iter.next().is_none());
}

// Keep the closure state across inner iterators. Poll twice past the
// first None, even when the underlying iterator could resume.
pub fn poll(it: impl Iterator<Item = u8>) -> [Option<u8>; 4] {
    let mut count = 0_u8;
    let mut pairs = it.flat_map(move |item| {
        count = count.wrapping_add(1);
        [count, item]
    });
    [pairs.next(), pairs.next(), pairs.next(), pairs.next()]
}

#[verify::test]
pub fn callback_state() {
    let events = poll([7_u8, 8].into_iter());
    assert!(events[0] == Some(1) && events[1] == Some(7));
    assert!(events[2] == Some(2) && events[3] == Some(8));
}

struct Resume(u8);

impl Iterator for Resume {
    type Item = u8;

    fn next(&mut self) -> Option<u8> {
        self.0 = self.0.wrapping_add(1);
        match self.0 {
            1 => Some(7),
            2 => None,
            _ => Some(9),
        }
    }
}

#[verify::test]
pub fn non_fused_outer() {
    let events = poll(Resume(0));
    assert!(events[0] == Some(1) && events[1] == Some(7));
    assert!(events[2].is_none() && events[3].is_none());
}

#[test]
fn examples() {
    order();
    skip_empty();
    callback_state();
    non_fused_outer();
}
