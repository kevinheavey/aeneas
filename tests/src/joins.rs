//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins

fn opt_add_1(b: bool, x: u32) -> u32 {
    let y = if b { 1 } else { 0 };
    x + y
}

fn opt_add_2(b: bool, x: u32) -> u32 {
    let y = if b { 1 } else { 0 };
    let z = if b { 1 } else { 0 };
    x + y + z
}

fn opt_add_1_or_panic(b: bool, x: u32) -> u32 {
    let y = if b { 1 } else { panic!() };
    x + y
}

fn opt_add_switch_1(a: u32, x: u32) -> u32 {
    let y = match a {
        0 => 0,
        1 => 1,
        _ => panic!(),
    };
    x + y
}

fn opt_add_switch_2(a: u32, x: u32) -> u32 {
    let y = match a {
        0 => 0,
        _ => panic!(),
    };
    x + y
}

enum Enum {
    V0,
    V1,
    V2,
}

fn use_enum(e: Enum, x: u32) -> u32 {
    use Enum::*;
    let y = match e {
        V0 => 0,
        V1 => 1,
        V2 => 2,
    };
    x + y
}

fn call_choose(b: bool, x: &mut u32, y: &mut u32) {
    let z = if b { x } else { y };
    *z = *z + 1;
}

struct SharedBool {
    value: bool,
}

fn shared_bool_scrutinee(k: &SharedBool, x: u32, y: u32) -> u32 {
    let f = if k.value { x } else { y };
    if x >= f {
        1
    } else {
        0
    }
}

fn shared_integer_scrutinee(n: &u8, x: u32, y: u32) -> u32 {
    let m = *n;
    let f = match m {
        0 => x,
        _ => y,
    };
    if x >= f {
        1
    } else {
        0
    }
}

// The shared aggregate is the same in every arm. The concrete reference,
// the nested symbolic option and the frozen mutable entries must survive
// the joins without introducing a backward result or duplicating the tail.
pub struct Aggregate<'a> {
    pub labels: &'a [u8],
    pub records: Vec<&'a mut [u8]>,
    pub cached: Option<&'a [&'a u8]>,
    pub written: bool,
    pub base: u32,
}

fn offset(a: &Aggregate<'_>) -> u32 {
    a.base
}

pub fn shared_aggregate(a: &Aggregate<'_>, first: bool, extra: bool) -> u32 {
    let x = if first { 12 } else { 17 };
    let y = if extra { 9 } else { 13 };
    let n = if a.written { x } else { y };
    offset(a).wrapping_add(n)
}

#[test]
fn check_shared_aggregate() {
    let mut page = [5];
    let mut a = Aggregate {
        labels: &[1, 2],
        records: vec![&mut page],
        cached: None,
        written: true,
        base: 4,
    };
    assert_eq!(shared_aggregate(&a, true, false), 16);
    assert_eq!(shared_aggregate(&a, false, true), 21);
    a.written = false;
    assert_eq!(shared_aggregate(&a, false, true), 13);
    assert_eq!(shared_aggregate(&a, true, false), 17);
    a.records[0][0] = 7;
    assert_eq!(page, [7]);
}
