//@ [!lean] skip
//@ [lean] known-failure
pub fn one<'l>(rows: &'l mut [u8]) -> Vec<&'l mut [u8]> {
    vec![&mut rows[1..]]
}
