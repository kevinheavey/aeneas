pub struct Record { pub info: u64, pub addend: i64 }
pub fn records(n: u64) -> [Option<Record>; 2] {
    if n == 0 { [None, None] } else { [Some(Record { info: n, addend: 1 }), None] }
}
pub fn total(n: u64) -> u64 {
    let [first, second] = records(n);
    let mut sum = 0u64;
    if let Some(Record { info, .. }) = first { sum = sum.wrapping_add(info); }
    if let Some(Record { info, .. }) = second { sum = sum.wrapping_add(info); }
    sum
}
