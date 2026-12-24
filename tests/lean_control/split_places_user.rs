pub fn fill(items: &mut [u32], i: usize) -> usize {
    let mut table = split_places::Table { items, used: 0 };
    table.put(i, 3);
    table.raise(i);
    table.used
}

pub fn clear(rows: &mut [&mut [u32]]) {
    split_places::clear(rows, 1, 2);
}
