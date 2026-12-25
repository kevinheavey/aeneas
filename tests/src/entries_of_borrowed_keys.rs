//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Look up a key which has a shared borrow in only one branch: the entry
//! mutably borrows the map, and the map holds shared borrows

use std::collections::HashMap;

pub struct Map<'a> {
    keys: Vec<(&'a [u8], u32)>,
    values: Vec<usize>,
}

pub struct Entry<'m, 'a> {
    map: &'m mut Map<'a>,
    key: (&'a [u8], u32),
    found: Option<usize>,
}

fn same(a: &(&[u8], u32), b: &(&[u8], u32)) -> bool {
    a.1 == b.1 && a.0.len() == b.0.len()
}

impl<'a> Map<'a> {
    pub fn entry<'m>(&'m mut self, key: (&'a [u8], u32)) -> Entry<'m, 'a> {
        let mut found = None;
        let mut i = 0;
        while i < self.keys.len() {
            if same(&self.keys[i], &key) {
                found = Some(i);
            }
            i += 1;
        }
        Entry { map: self, key, found }
    }
}

impl<'m, 'a> Entry<'m, 'a> {
    pub fn or_insert(self, value: usize) -> &'m mut usize {
        let i = match self.found {
            Some(i) => i,
            None => {
                self.map.keys.push(self.key);
                self.map.values.push(value);
                self.map.values.len() - 1
            }
        };
        &mut self.map.values[i]
    }
}

pub fn branch<'a>(map: &mut Map<'a>, out: &mut Vec<u32>, name: &'a [u8], k: u32, own: bool) -> usize {
    let i = if own {
        out.push(k);
        out.len()
    } else {
        *map.entry((name, k)).or_insert(out.len() + 10)
    };
    out.push(1);
    i
}

pub fn update<'a>(map: &mut Map<'a>, name: &'a [u8], k: u32, own: bool) -> usize {
    if !own {
        *map.entry((name, k)).or_insert(5) += 1;
    }
    map.values.len()
}

/// The pattern of a linker's output sections
pub fn assign<'a>(all: &[(&'a [u8], Option<u32>)], unique: u32) -> (usize, usize, Vec<u32>) {
    let mut map = Map { keys: Vec::new(), values: Vec::new() };
    let mut out = Vec::new();
    let mut sum = 0;
    for &(name, linked) in all {
        let i = if name.len() == 7 {
            out.push(unique);
            out.len()
        } else if let Some(k) = linked {
            *map.entry((name, k)).or_insert(out.len() + 10)
        } else {
            out.push(3);
            out.len()
        };
        out.push(i as u32);
        sum += i;
    }
    (sum, map.values.len(), out)
}

/// The entry is opaque here: we can't look into it for the borrows of the key
pub fn std_branch<'a>(map: &mut HashMap<(&'a [u8], u32), usize>, out: &mut Vec<u32>, name: &'a [u8], k: u32, own: bool) -> usize {
    let i = if own {
        out.push(k);
        out.len()
    } else {
        *map.entry((name, k)).or_insert(out.len() + 10)
    };
    out.push(1);
    i
}

pub fn std_assign<'a>(all: &[(&'a [u8], Option<u32>)], unique: u32) -> usize {
    let mut map: HashMap<(&'a [u8], u32), usize> = HashMap::new();
    let mut out: Vec<u32> = Vec::new();
    let mut sum = 0;
    for &(name, linked) in all {
        sum += if name.len() == 7 {
            out.push(unique);
            out.len()
        } else if let Some(k) = linked {
            *map.entry((name, k)).or_insert(out.len() + 10)
        } else {
            out.push(3);
            out.len()
        };
    }
    sum
}
