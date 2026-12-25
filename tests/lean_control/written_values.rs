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
    pub fn skipped_rows(t: Table) {
        for row in t.iter_mut() {
            if row[0] == 4 {
                continue;
            }
            row[1] = 100;
            if row.len() > 3 {
                row[3] = 101;
            }
        }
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
    /// Loops that skip the rest of their body
    pub fn skipped(v: &mut Vec<u64>) {
        for i in 0..v.len() {
            if v[i] == 2 {
                continue;
            }
            if v[i] == 4 {
                v[0] += 1;
                continue;
            }
            v[i] += 10;
            if i > 1 {
                v[1] += 1;
            }
        }
    }
    pub fn question(v: &mut Vec<u64>) {
        fn run(v: &mut [u64]) -> Option<()> {
            for i in 0..9 {
                let x = v.get_mut(i)?;
                if *x == 3 {
                    continue;
                }
                *x += 10;
            }
            Some(())
        }
        if run(v).is_none() {
            v.push(7);
        }
    }
    /// Arms that write to different places, and leave the loop or not
    pub fn arms(v: &mut Vec<u64>) {
        let mut last = 0;
        for i in 0..5 {
            match v[i] {
                1 => v[1] = 3,
                3 => {
                    v[0] += 5;
                    last = i as u64;
                }
                4 => {
                    v[4] = 8;
                    break;
                }
                _ => v[2] = 0,
            }
            v[i] += 20;
        }
        v.push(last);
    }
    /// A vector of mutable borrows
    pub fn pieces(v: &mut Vec<u64>) {
        let mut pieces: Vec<&mut [u64]> = Vec::new();
        let (a, rest) = v.split_at_mut(1);
        let (b, c) = rest.split_at_mut(2);
        pieces.push(a);
        pieces.push(b);
        pieces.push(c);
        if let Some(piece) = pieces.pop() {
            piece[1] = 100;
        }
        for piece in pieces {
            piece[0] += 50;
        }
    }
    pub fn pieces_in_loop(v: &mut Vec<u64>) {
        let mut rest: &mut [u64] = v;
        let mut pieces: Vec<&mut [u64]> = Vec::new();
        while rest.len() > 1 {
            let (a, b) = std::mem::take(&mut rest).split_at_mut(2);
            pieces.push(a);
            rest = b;
        }
        rest[0] = 9;
        for piece in pieces {
            piece[1] = piece[0] + 40;
        }
    }
    pub struct Run<'a> {
        at: usize,
        slots: &'a mut [u64],
    }
    pub fn runs(v: &mut Vec<u64>) {
        let (a, b) = v.split_at_mut(3);
        let mut runs = Vec::new();
        runs.push(Run { at: 2, slots: a });
        runs.push(Run { at: 0, slots: b });
        for run in runs {
            run.slots[run.at] = 60 + run.at as u64;
        }
    }
    /// A closure that the loop calls, with several captures
    pub fn local_closure(v: &mut Vec<u64>) {
        let mut sum = 0;
        let mut at = 4;
        let mut put = |x: u64| {
            if x == 40 {
                return false;
            }
            v[at] += x;
            sum += x;
            at -= 1;
            true
        };
        put(1);
        for x in [10, 20, 40, 80] {
            if !put(x) {
                break;
            }
        }
        put(2);
        v.push(sum);
        v.push(at as u64);
    }
    pub fn optional(v: &mut Vec<u64>) {
        let mut some = Some(v.clone());
        if let Some(slots) = some.as_deref_mut() {
            slots[3] = 70;
        }
        if let Some(slots) = some {
            v[0] = slots[3] + slots[4];
        }
    }
    /// Loops that update two buffers and also give a value: each has to arrive
    /// in its own place
    pub fn two_iterators(v: &mut Vec<u64>) {
        fn run(a: &mut [u64], b: &mut [u64]) -> usize {
            let mut n = 0;
            let mut bs = b.iter_mut();
            for a in a.iter_mut() {
                let Some(b) = bs.next() else { break };
                *a = 10;
                *b = 20;
                n += 1;
            }
            n
        }
        let (a, b) = v.split_at_mut(3);
        let n = run(a, b);
        v.push(n as u64);
    }
    pub fn three_iterators(v: &mut Vec<u64>) {
        fn run(a: &mut [u64], b: &mut [u64], c: &mut [u64]) -> (u64, u64) {
            let (mut sum, mut last) = (0, 0);
            let mut cs = c.iter_mut();
            let mut bs = b.iter_mut();
            for a in a.iter_mut() {
                let Some(b) = bs.next() else { break };
                sum += *a;
                *b = 20;
                let Some(c) = cs.next() else { break };
                *a = 10;
                last = *c;
                *c = 30;
            }
            (sum, last)
        }
        let mut other = [7, 8, 9];
        let (a, b) = v.split_at_mut(2);
        let (sum, last) = run(a, b, &mut other);
        v.push(sum * 100 + last);
        v.push(other[0] * 100 + other[2]);
    }
    /// Loops that leave before they use their second iterator
    pub fn leave_first(v: &mut Vec<u64>) {
        fn stop(a: &mut [u64], b: &mut [u64]) {
            let mut bs = b.iter_mut();
            for a in a.iter_mut() {
                if *a == 2 {
                    break;
                }
                if let Some(b) = bs.next() {
                    *b = *a + 10;
                }
            }
        }
        fn leave(a: &mut [u64], b: &mut [u64]) -> u64 {
            let mut bs = b.iter_mut();
            for a in a.iter_mut() {
                if *a == 12 {
                    return 8;
                }
                *a += 1;
                if let Some(b) = bs.next() {
                    *b += 20;
                }
            }
            1
        }
        let (a, b) = v.split_at_mut(3);
        stop(a, b);
        let n = leave(b, a);
        v.push(n);
        let (a, b) = v.split_at_mut(3);
        let n = leave(a, b);
        v.push(n);
    }
    /// Two loops in a row, of which the second one can leave
    pub fn loops_then_leave(v: &mut Vec<u64>) {
        fn run(a: &mut [u64], b: &mut [u64]) -> bool {
            for a in a.iter_mut() {
                *a += 30;
            }
            for b in b.iter_mut() {
                if *b == 5 {
                    return false;
                }
                *b += 40;
            }
            true
        }
        let (a, b) = v.split_at_mut(3);
        let all = run(a, b);
        v.push(all as u64);
    }
}
