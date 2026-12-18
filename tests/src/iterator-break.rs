//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

// Both iterator exhaustion and a matching byte leave through a common
// StorageDead sequence, including the reborrow used for next().
pub fn prefix_sum(bytes: &[u8]) -> u32 {
    let mut sum = 0u32;
    for &b in bytes {
        if b == 0 {
            break;
        }
        sum = sum.wrapping_add(u32::from(b));
    }
    sum
}

// The inner loop has its own breaks, and the outer iterator is still
// needed on the backedge after the inner loop finishes.
pub fn nested(a: &[u8], b: &[u8]) -> u32 {
    let mut sum = 0u32;
    for &x in a {
        if x == 0 {
            break;
        }
        for &y in b {
            if y == 0 {
                break;
            }
            sum = sum.wrapping_add(u32::from(x) * u32::from(y));
        }
    }
    sum
}

#[verify::test]
pub fn checks() {
    assert!(prefix_sum(&[]) == 0);
    assert!(prefix_sum(&[0, 1]) == 0);
    assert!(prefix_sum(&[1, 2, 0, 5]) == 3);
    assert!(prefix_sum(&[255, 1]) == 256);
    assert!(nested(&[1, 2, 0, 8], &[3, 4, 0, 9]) == 21);
    assert!(nested(&[1, 2], &[3, 4]) == 21);
    assert!(nested(&[2], &[0, 5]) == 0);
}
