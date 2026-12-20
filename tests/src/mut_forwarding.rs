//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods
#![feature(register_tool)]
#![register_tool(verify)]

pub fn visit_mut<T, U>(value: &mut T, f: impl FnOnce(&mut T) -> U) -> U {
    f(value)
}

pub fn with_borrow(value: &mut u8, delta: u8) -> Result<u8, u8> {
    visit_mut(value, move |x| {
        let old = *x;
        *x = delta;
        if old == 0 {
            Err(delta)
        } else {
            Ok(old)
        }
    })
}

pub fn once(value: &mut u8, f: impl FnOnce(&mut u8)) {
    f(value)
}

pub fn bump(value: &mut u8) {
    visit_mut(value, |x| *x = 19);
}

pub fn own_value<T, U>(x: T, f: impl FnOnce(T) -> U) -> U {
    f(x)
}

pub fn read_only(x: &u8, f: impl FnOnce(&u8) -> u8) -> u8 {
    f(x)
}

#[verify::test]
pub fn check() {
    let mut x = 12;
    assert!(matches!(with_borrow(&mut x, 0), Ok(12)));
    assert!(x == 0);
    assert!(matches!(with_borrow(&mut x, 7), Err(7)));
    assert!(x == 7);
    bump(&mut x);
    assert!(x == 19);
    once(&mut x, |v| *v = 19);
    assert!(read_only(&x, |v| *v) == x);
    assert!(own_value(x, |v| v + 1) == 20);
}

#[test]
fn native() {
    check();
}
