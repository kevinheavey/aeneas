//@ [!lean] skip
//@ [lean] aeneas-args=-filter-trait-methods -strict-joins
//! `Vec::retain` with closures that change what they capture

/// Remove duplicates that follow each other, and count the calls
pub fn dedup(xs: &mut Vec<u32>, calls: &mut u32) {
    let mut last = None;
    xs.retain(|&x| {
        *calls += 1;
        let new = last != Some(x);
        last = Some(x);
        new
    });
}

/// The items are not `Copy`
pub fn split(rows: &mut Vec<Vec<u32>>, len: usize, sizes: &mut Vec<usize>) {
    rows.retain(|row| {
        if row.len() < len {
            return true;
        }
        sizes.push(row.len());
        false
    });
}

pub struct Store {
    pub items: Vec<u32>,
    pub dropped: u32,
}

/// Two fields, and a closure which returns from a loop
impl Store {
    pub fn remove(&mut self, keys: &[u32]) {
        let dropped = &mut self.dropped;
        self.items.retain(|x| {
            for k in keys {
                if k == x {
                    *dropped += 1;
                    return false;
                }
            }
            true
        });
    }
}

pub fn halve(xs: &mut Vec<u32>, sum: &mut u32) {
    xs.retain_mut(|x| {
        *x /= 2;
        *sum ^= *x;
        *x != 0
    });
}

/// We keep the call
pub fn plain(xs: &mut Vec<u32>, key: u32) {
    xs.retain(|&x| x != key);
}

/// Nobody reads the counter afterwards: we keep the call
pub fn select(xs: &mut Vec<u32>, keep: &[bool]) {
    let mut i = 0;
    xs.retain(|_| {
        i += 1;
        keep[i - 1]
    });
}

pub fn select_count(xs: &mut Vec<u32>, keep: &[bool]) -> usize {
    let mut i = 0;
    xs.retain(|_| {
        i += 1;
        keep[i - 1]
    });
    i
}

/// The same with an early return: the vector [seen] is only dropped
pub fn unique(xs: &mut Vec<u32>) -> bool {
    for x in xs.iter() {
        if *x >= 8 {
            return false;
        }
    }
    let mut seen = vec![false; 8];
    xs.retain(|x| {
        let word = &mut seen[*x as usize];
        let new = !*word;
        *word = true;
        new
    });
    true
}
