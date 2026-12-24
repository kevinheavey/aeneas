//@ [!lean] skip
//@ [lean] known-failure
//! Replacing mutable borrows needs a backward function through the slice, so
//! this has to be rejected.
pub fn fill<'l>(mut from: Vec<&'l mut [u8]>, data: &mut [&'l mut [u8]]) {
    for k in 0..data.len() {
        if let Some(x) = from.pop() {
            data[k] = x;
        }
    }
}
