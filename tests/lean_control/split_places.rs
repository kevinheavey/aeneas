//! A dependency: rustc has already split its places at each dereference.

pub struct Table<'a> {
    pub items: &'a mut [u32],
    pub used: usize,
}

impl Table<'_> {
    pub fn put(&mut self, i: usize, value: u32) {
        self.items[i] = value;
        self.used += 1;
    }

    pub fn raise(&mut self, i: usize) {
        if let Some(item) = self.items.get_mut(i) {
            *item += 1;
        }
    }
}

pub fn clear(rows: &mut [&mut [u32]], i: usize, j: usize) {
    rows[i][j] = 0;
}
