//@ [!lean] skip
#![feature(register_tool)]
#![register_tool(verify)]

// Each string test introduces another else block. At the default OCaml
// Format indentation cap, the last calls used to lose their arguments.
pub fn index(s: &str) -> u8 {
    match s {
        "case-00" => 0,
        "case-01" => 1,
        "case-02" => 2,
        "case-03" => 3,
        "case-04" => 4,
        "case-05" => 5,
        "case-06" => 6,
        "case-07" => 7,
        "case-08" => 8,
        "case-09" => 9,
        "case-10" => 10,
        "case-11" => 11,
        "case-12" => 12,
        "case-13" => 13,
        "case-14" => 14,
        "case-15" => 15,
        "case-16" => 16,
        "case-17" => 17,
        "case-18" => 18,
        "case-19" => 19,
        "case-20" => 20,
        "case-21" => 21,
        "case-22" => 22,
        "case-23" => 23,
        "case-24" => 24,
        "case-25" => 25,
        "case-26" => 26,
        "case-27" => 27,
        "case-28" => 28,
        "case-29" => 29,
        "case-30" => 30,
        "case-31" => 31,
        "case-32" => 32,
        "case-33" => 33,
        "case-34" => 34,
        "case-35" => 35,
        _ => 255,
    }
}

#[verify::test]
pub fn check_deep_match() {
    assert!(index("case-35") == 35);
    assert!(index("other") == 255);
}

#[test]
fn native() {
    check_deep_match();
}
