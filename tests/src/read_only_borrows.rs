//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Mutable borrows which the crate only reads through, because they are behind
//! shared borrows: see `src/ReadOnlyBorrows.ml`.

pub struct Resolution<'a> {
    pub key: &'a u32,
    pub ids: Vec<&'a mut [u32]>,
    pub defined: Vec<usize>,
    pub names: Vec<&'a [u8]>,
}

fn name<'a>(r: &Resolution<'a>, i: usize) -> Option<&'a [u8]> {
    if r.ids[i][0] == *r.key {
        None
    } else {
        Some(r.names[i])
    }
}

/// The loop keeps borrows from inside the structure
pub fn defined_names<'a>(r: &Resolution<'a>) -> Vec<&'a [u8]> {
    let mut names = Vec::new();
    for &i in &r.defined {
        if let Some(name) = name(r, i) {
            names.push(name);
        }
    }
    names
}

pub struct Rows<'a> {
    pub rows: Vec<&'a mut [u32]>,
    pub defined: Vec<usize>,
    pub names: Vec<&'a [u8]>,
}

fn row_name<'a>(r: &Rows<'a>, i: usize) -> Option<&'a [u8]> {
    if r.rows[i][0] == 0 {
        None
    } else {
        Some(r.names[i])
    }
}

pub fn defined_rows<'a>(r: &Rows<'a>) -> Vec<&'a [u8]> {
    let mut names = Vec::new();
    for at in 0..r.defined.len() {
        if let Some(name) = row_name(r, r.defined[at]) {
            names.push(name);
        }
    }
    names
}

/// This one has to stay a mutable borrow
pub struct Counter<'a> {
    pub count: &'a mut u64,
    pub step: u64,
}

pub fn step(counter: &mut Counter<'_>) {
    *counter.count += counter.step;
}

pub fn count(counter: &Counter<'_>) -> u64 {
    *counter.count
}

pub fn count_steps(count: &mut u64, n: usize) {
    let mut counter = Counter { count, step: 2 };
    for _ in 0..n {
        step(&mut counter);
    }
}
