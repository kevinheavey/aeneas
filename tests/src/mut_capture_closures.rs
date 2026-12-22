//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]
//! Closures which capture mutable borrows, given to functions of the standard
//! library. The regions of the borrows are independent: ending one of them
//! mustn't re-open the projections of the others.

pub struct Input<'a> {
    pub name: &'a str,
    pub group: u32,
}

/// Two mutable captures, and elements which themselves contain borrows.
pub fn ranks(inputs: &[Input<'_>], base: u32) -> Vec<u32> {
    let mut rank = base;
    let mut group = 0;
    inputs
        .iter()
        .map(|input| {
            if input.group == 0 || input.group != group {
                rank += 1024;
            }
            group = input.group;
            rank
        })
        .collect()
}

#[verify::test]
pub fn check_ranks() {
    let inputs = [
        Input {
            name: "a",
            group: 0,
        },
        Input {
            name: "b",
            group: 1,
        },
        Input {
            name: "c",
            group: 1,
        },
        Input {
            name: "d",
            group: 0,
        },
        Input {
            name: "e",
            group: 0,
        },
    ];
    let ys = ranks(&inputs, 5);
    assert!(ys.len() == 5);
    assert!(ys[0] == 1029 && ys[1] == 2053 && ys[2] == 2053);
    assert!(ys[3] == 3077 && ys[4] == 4101);
}

/// One capture, and an output which is a tuple.
pub fn sums(xs: &[u32]) -> Vec<(u32, u32)> {
    let mut sum = 0;
    xs.iter()
        .map(|x| {
            sum += *x;
            (*x, sum)
        })
        .collect()
}

#[verify::test]
pub fn check_sums() {
    let ys = sums(&[3, 4]);
    assert!(ys.len() == 2 && ys[0] == (3, 3) && ys[1] == (4, 7));
}

pub struct Two<'a, 'b> {
    pub x: &'a mut u32,
    pub y: &'b mut u32,
}

/// The backward functions of independent regions, chained.
pub fn pass<'a, 'b>(t: Two<'a, 'b>) -> Two<'a, 'b> {
    *t.x += 1;
    *t.y += 2;
    t
}

#[verify::test]
pub fn pass_thrice() {
    let mut x = 0;
    let mut y = 0;
    let t = pass(pass(pass(Two {
        x: &mut x,
        y: &mut y,
    })));
    *t.x += 10;
    assert!(x == 13);
    assert!(y == 6);
}
