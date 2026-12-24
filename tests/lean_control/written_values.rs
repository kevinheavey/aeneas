//! Functions that write through mutable borrows in many ways. `check.sh` runs
//! them with `written_values_run.rs`, evaluates their translations on the same
//! input with `WrittenValuesRun.lean`, and compares what both print.

/// Functions on a table of mutable borrows
pub mod table {
    pub type Table<'a, 'b> = &'a mut [&'b mut [u64]];

    pub fn index(t: Table) {
        t[1][0] = 100;
        t[1][1] += t[0][2];
    }
    pub fn index_loop(t: Table) {
        for i in 0..t.len() {
            t[i][1] = 100 + i as u64;
        }
    }
    pub fn nested_loops(t: Table) {
        for row in t.iter_mut() {
            for x in row.iter_mut() {
                *x += 10;
            }
        }
    }
    pub fn early_exit(t: Table) {
        for row in t.iter_mut() {
            for x in row.iter_mut() {
                if *x == 5 {
                    return;
                }
                *x += 10;
            }
        }
    }
    pub fn enumerate(t: Table) {
        for (i, row) in t.iter_mut().enumerate() {
            row[0] = 100 + i as u64;
        }
    }
    pub fn zip(t: Table) {
        let by = [20, 30, 40];
        for (row, by) in t.iter_mut().zip(&by) {
            row[1] += *by;
        }
    }
    pub fn zip_short(t: Table) {
        let by = [20, 30];
        for (row, by) in t.iter_mut().zip(&by) {
            for x in row.iter_mut() {
                *x += *by;
            }
        }
    }
    fn row<'a>(t: &'a mut [&mut [u64]], i: usize) -> &'a mut [u64] {
        t[i]
    }
    pub fn returned_row(t: Table) {
        row(t, 2)[1] = 100;
        row(t, 2)[2] += 1;
    }
    fn put(t: &mut [&mut [u64]], i: usize, x: u64) -> Option<()> {
        *t.get_mut(i)?.get_mut(2)? = x;
        Some(())
    }
    pub fn get_mut(t: Table) {
        for i in 0..5 {
            let _ = put(t, i, 100 + i as u64);
        }
    }
    pub trait Rows {
        fn set(&mut self, i: usize, j: usize, x: u64);
    }
    impl Rows for [&mut [u64]] {
        fn set(&mut self, i: usize, j: usize, x: u64) {
            self[i][j] = x;
        }
    }
    fn fill<R: Rows + ?Sized>(rows: &mut R, cells: &[(usize, usize)]) {
        for &(i, j) in cells {
            rows.set(i, j, 100 + j as u64);
        }
    }
    pub fn through_trait(t: Table) {
        fill(t, &[(0, 1), (2, 3), (1, 0)]);
        t.set(0, 0, 7);
    }
    pub struct Shape {
        width: usize,
    }
    impl Shape {
        fn store(&self, t: &mut [&mut [u64]], i: usize, x: u64) {
            t[i / self.width][i % self.width] = x;
        }
    }
    pub fn method(t: Table) {
        let shape = Shape { width: 2 };
        shape.store(t, 1, 100);
        shape.store(t, 4, 101);
    }
}

/// Functions on a vector
pub mod flat {
    pub fn zip(v: &mut Vec<u64>) {
        let by = [20, 30, 40];
        for (x, by) in v.iter_mut().zip(&by) {
            *x += *by;
        }
    }
    pub fn loops_in_a_row(v: &mut Vec<u64>) {
        for i in 0..3 {
            v[i] += 10;
        }
        for i in 2..5 {
            v[i] *= 2;
        }
        v.push(100);
    }
    pub struct Writer<'a> {
        slots: &'a mut [u64],
        next: usize,
    }
    impl Writer<'_> {
        fn put(&mut self, x: u64) {
            self.slots[self.next] = x;
            self.next += 1;
        }
    }
    pub struct Writers<'a> {
        left: Writer<'a>,
        right: Writer<'a>,
    }
    fn write_both(w: &mut Writers<'_>, xs: &[u64]) {
        for &x in xs {
            w.left.put(x);
        }
        for &x in xs {
            w.right.put(x + 1);
        }
    }
    pub fn struct_loops(v: &mut Vec<u64>) {
        let (left, right) = v.split_at_mut(2);
        let left = Writer { slots: left, next: 0 };
        let right = Writer { slots: right, next: 1 };
        write_both(&mut Writers { left, right }, &[50, 60]);
    }
    pub fn matched(v: &mut Vec<u64>) {
        match v[1] {
            2 => {
                v[1] = 100;
                v[2] = v[1] + 1;
            }
            _ => v[0] = 0,
        }
    }
    pub fn slice_pattern(v: &mut Vec<u64>) {
        let (first, sum) = match &v[..] {
            [first, second, .., last] => (*first, *second + *last),
            _ => (0, 0),
        };
        v[0] = sum;
        v[4] = first;
    }
    pub fn constructors(v: &mut Vec<u64>) {
        let some = v.pop().map(Some);
        if let Some(Some(x)) = some {
            v.push(x + 1);
        }
        if let Some(Ok(x)) = v.first().copied().map(Ok::<u64, ()>) {
            v.push(x + 100);
        }
    }
    pub fn closure_early_return(v: &mut Vec<u64>) {
        fn run(v: &mut Vec<u64>, n: usize) -> Result<(), u64> {
            let mut set = |i: usize| -> Result<(), u64> {
                if i > 2 {
                    return Err(1);
                }
                v[i] += 100;
                Ok(())
            };
            let mut i = 0;
            while i < n {
                set(i)?;
                i += 1;
            }
            Ok(())
        }
        if run(v, 5).is_err() {
            v.push(9);
        }
    }
    fn each<F: FnMut(usize)>(n: usize, mut sink: F) {
        for i in 0..n {
            sink(i);
        }
    }
    pub fn closure_by_value(v: &mut Vec<u64>) {
        each(3, |i| v[i] += 100);
        v[0] += 1;
    }
    pub fn nested_closures(v: &mut Vec<u64>) {
        let mut count = 0;
        let mut add = |i: usize| {
            v[i] += 100;
            count += 1;
        };
        let mut twice = |i: usize| {
            add(i);
            add(i + 1);
        };
        each(3, |i| twice(i));
        add(4);
        v.push(count);
    }
}
