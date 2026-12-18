//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
#![feature(register_tool)]
#![register_tool(verify)]

pub struct FieldError {
    pub name: &'static str,
}

impl FieldError {
    fn new(name: &'static str) -> Self {
        Self { name }
    }
}

pub fn narrow(value: u64, field: &'static str) -> Result<u32, FieldError> {
    u32::try_from(value).map_err(|_| FieldError::new(field))
}

pub fn checked_word(value: i64) -> bool {
    (i64::from(i32::MIN)..=i64::from(u32::MAX)).contains(&value)
}

pub fn halves(value: u64) -> (u32, u32) {
    (
        u32::try_from(value >> 32).expect("high"),
        u32::try_from(value & u64::from(u32::MAX)).expect("low"),
    )
}

#[verify::test]
pub fn boundaries() {
    match narrow(u32::MAX as u64, "value") {
        Ok(x) => assert!(x == u32::MAX),
        Err(_) => panic!(),
    }
    match narrow(1 << 32, "value") {
        Ok(_) => panic!(),
        Err(_) => (),
    }
    assert!(!checked_word(-2147483649));
    assert!(checked_word(-2147483648));
    assert!(checked_word(4294967295));
    assert!(!checked_word(4294967296));
    let (a, b) = halves(0x0123456789abcdef);
    assert!(a == 0x01234567 && b == 0x89abcdef);
}
