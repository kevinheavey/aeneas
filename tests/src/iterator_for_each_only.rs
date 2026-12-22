//@ [!lean] skip
//! Nothing calls [Iterator::next] in this crate: Charon does not translate it,
//! or omits it from the declaration groups. We need it to inline [for_each].
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Log {
    pub rows: Vec<(u64, u64)>,
}

impl Log {
    pub fn put(&mut self, at: u64, x: u64) {
        self.rows.push((at, x));
    }
}

pub fn nested(log: &mut Log, base: u64, xs: &[u64]) {
    let mut put = |at: u64, x: &u64| log.put(base ^ at, *x);
    xs.iter().for_each(|x| put(1, x));
}

pub fn clear(xs: &mut [u64]) {
    xs.iter_mut().for_each(|x| *x = 0);
}

pub fn append(out: &mut Vec<u64>, xs: Vec<u64>) {
    xs.into_iter().for_each(|x| out.push(x));
}

#[verify::test]
pub fn check() {
    let mut log = Log { rows: Vec::new() };
    nested(&mut log, 4, &[10, 11]);
    assert!(log.rows.len() == 2);
    assert!(log.rows[1].0 == 5 && log.rows[1].1 == 11);
    let mut a = [1, 2];
    clear(&mut a);
    assert!(a[0] == 0 && a[1] == 0);
    let mut v = Vec::new();
    v.push(7);
    let mut w = Vec::new();
    append(&mut w, v);
    assert!(w.len() == 1 && w[0] == 7);
}
