// Indexing the Vec creates a shared loan whose inner mutable reference
// remains when the outer loan ends. The final addition forces a join.
pub fn pick_vec(rows: &Vec<&mut [u32]>, row: usize, column: usize) -> u32 {
    let mut value = 0;
    if let Some(global) = rows[row].get(column) {
        value = *global;
    }
    value.wrapping_add(11)
}

// Here the inner reference is part of the shared input. The two
// continuations can be translated separately if matching fails.
pub fn pick_slice(rows: &[&mut [u32]], row: usize, column: usize) -> u32 {
    let mut value = 0;
    if let Some(global) = rows[row].get(column) {
        value = *global;
    }
    value.wrapping_add(11)
}
