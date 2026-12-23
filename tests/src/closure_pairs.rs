//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Closures over two mutable references, which return with their new values.

/// The later of two touching spans is dropped once the earlier one covers it.
pub fn join_spans(spans: &mut Vec<(u32, u32)>) {
    spans.dedup_by(|next, last| {
        if next.0 <= last.1 {
            if last.1 < next.1 {
                last.1 = next.1;
            }
            true
        } else {
            false
        }
    });
}

/// Both references are updated: a kept element retains what it was given as the
/// current element, and the last one kept retains the update of each later call.
pub fn count(xs: &mut Vec<u32>, step: u32) {
    let mut calls = 0;
    xs.dedup_by(move |current, last| {
        calls += 1;
        *last += step;
        if *current == 0 {
            true
        } else {
            *current += calls;
            false
        }
    });
}

#[verify::test]
fn joins() {
    let mut spans = Vec::new();
    join_spans(&mut spans);
    assert!(spans.is_empty());
    spans.push((0, 3));
    spans.push((2, 5));
    spans.push((4, 4));
    spans.push((7, 8));
    spans.push((8, 9));
    join_spans(&mut spans);
    assert!(spans.len() == 2);
    assert!(spans[0].0 == 0 && spans[0].1 == 5);
    assert!(spans[1].0 == 7 && spans[1].1 == 9);
}

#[verify::test]
fn updates() {
    let mut xs = Vec::new();
    xs.push(10);
    count(&mut xs, 100);
    assert!(xs.len() == 1 && xs[0] == 10);
    xs.push(0);
    xs.push(20);
    xs.push(30);
    xs.push(0);
    count(&mut xs, 100);
    assert!(xs.len() == 3);
    assert!(xs[0] == 210 && xs[1] == 122 && xs[2] == 133);
}

#[test]
fn native() {
    joins();
    updates();
}
