//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn digit(byte: u8, radix: u32) -> Option<u32> {
    char::from(byte).to_digit(radix)
}

pub fn last_chunk<T>(s: &[T], width: usize) -> Option<&[T]> {
    let mut last = None;
    for piece in s.chunks(width) {
        last = Some(piece);
    }
    last
}

pub fn lengths(s: &[u8], width: usize) -> Vec<usize> {
    s.chunks(width).map(|chunk| chunk.len()).collect()
}

#[verify::test]
pub fn digits() {
    assert!(digit(b'0', 2) == Some(0));
    assert!(digit(b'2', 2).is_none());
    assert!(digit(b'9', 10) == Some(9));
    assert!(digit(b'A', 16) == Some(10));
    assert!(digit(b'f', 16) == Some(15));
    assert!(digit(b'G', 16).is_none());
    assert!(digit(b'Z', 36) == Some(35));
    assert!(digit(255, 36).is_none());
}

#[verify::test]
pub fn tails() {
    let data = [10u8, 11, 12, 13, 14];
    let mut chunks = data.chunks(2);
    let head = chunks.next().unwrap();
    assert!(head.len() == 2 && head[0] == 10 && head[1] == 11);
    let mid = chunks.next().unwrap();
    assert!(mid.len() == 2 && mid[0] == 12 && mid[1] == 13);
    let end = chunks.next().unwrap();
    assert!(end.len() == 1 && end[0] == 14);
    assert!(chunks.next().is_none());
    assert!(chunks.next().is_none());
    assert!(last_chunk(&data, 3).unwrap()[0] == 13);
    assert!(last_chunk::<u8>(&[], 5).is_none());
    let all = lengths(&data, usize::MAX);
    assert!(all.len() == 1 && all[0] == 5);
}

#[test]
fn native() {
    digits();
    tails();
}

#[test]
#[should_panic]
fn chunks_must_be_nonzero() {
    let _ = last_chunk::<u8>(&[], 0);
}

#[test]
#[should_panic]
fn radix_cannot_be_one() {
    let _ = digit(b'0', 1);
}

#[test]
#[should_panic]
fn radix_cannot_exceed_thirty_six() {
    let _ = digit(b'0', 37);
}
