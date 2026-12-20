//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn last_even(xs: &[u8]) -> (Option<u8>, Option<u8>, Option<u8>) {
    let mut it = xs.iter();
    let hit = it.rfind(|&&v| v & 1 == 0);
    (hit.copied(), it.next().copied(), it.next_back().copied())
}

pub fn stateful(xs: &[u8]) -> Option<u8> {
    let mut stop = false;
    xs.iter()
        .rfind(move |_| {
            let found = stop;
            stop = true;
            found
        })
        .copied()
}

pub fn reversed(xs: &[u8]) -> (Option<u8>, Option<u8>) {
    let mut it = xs.iter().rev();
    let hit = it.find(|&&v| v & 1 == 0);
    (hit.copied(), it.next().copied())
}

#[verify::test]
pub fn checks() {
    let (hit, head, tail) = last_even(&[2, 3, 4, 5]);
    assert!(hit == Some(4) && head == Some(2) && tail == Some(3));
    let (hit, head, tail) = last_even(&[1, 3]);
    assert!(hit.is_none() && head.is_none() && tail.is_none());
    assert!(stateful(&[7, 8, 9]) == Some(8));
    assert!(stateful(&[9]).is_none());
    let (hit, next) = reversed(&[2, 3, 4, 5]);
    assert!(hit == Some(4) && next == Some(3));
}

#[test]
fn run() {
    checks();
}
