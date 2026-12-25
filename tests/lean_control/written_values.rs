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
    /// Iterators which are split into their parts (`split_iterators`), with
    /// sides of different lengths
    pub fn zip_both(v: &mut Vec<u64>) {
        fn swap(a: &mut [u64], b: &mut [u64]) {
            for (i, (x, y)) in a.iter_mut().zip(b.iter_mut()).enumerate() {
                *x = *y + 10 * i as u64;
                *y = 100;
            }
        }
        let (a, b) = v.split_at_mut(2);
        swap(a, b);
        swap(b, a);
    }
    pub fn zip_three(v: &mut Vec<u64>) {
        let (a, b) = v.split_at_mut(1);
        let (b, c) = b.split_at_mut(2);
        for ((x, y), (i, z)) in a.iter_mut().zip(b.iter_mut()).zip(c.iter_mut().enumerate()) {
            *x += 10;
            *y += *x;
            *z = i as u64;
        }
        let mut pairs = c.iter_mut().zip(b.iter_mut());
        while let Some((z, y)) = pairs.next() {
            if *y == 3 {
                *z = 7;
                break;
            }
            *z += *y;
            *y = 0;
        }
    }
    pub fn zip_leaves(v: &mut Vec<u64>) {
        fn leave(a: &[u64], b: &mut [u64]) -> bool {
            for (x, y) in a.iter().zip(b) {
                if *x == 2 {
                    return true;
                }
                *y += *x;
            }
            false
        }
        let a = [6, 1, 2, 9];
        let left = leave(&a, v);
        let not_left = leave(&a[..2], &mut v[1..]);
        v.push(left as u64);
        v.push(not_left as u64);
    }
    pub fn chunks(v: &mut Vec<u64>) {
        for chunk in v.chunks_mut(2) {
            let n = chunk.len() as u64;
            chunk[0] += 10 * n;
        }
        for (i, chunk) in v.chunks_mut(4).enumerate() {
            chunk[0] += 100 * i as u64;
        }
        for (i, chunk) in v.chunks_exact_mut(3).enumerate() {
            chunk[2] += 1000 * (i as u64 + 1);
        }
        for chunk in v.chunks_mut(100) {
            chunk[1] = 0;
        }
        for chunk in v.chunks_exact_mut(6) {
            chunk[1] = 1;
        }
    }
    pub fn zip_chunks(v: &mut Vec<u64>) {
        fn sums(jobs: &[u64], gaps: &mut [u64]) {
            for (index, (jobs, gaps)) in jobs.chunks(2).zip(gaps.chunks_mut(3)).enumerate() {
                gaps[gaps.len() - 1] = index as u64;
                gaps[0] += jobs.iter().sum::<u64>();
            }
        }
        sums(&[1, 10, 100], v);
        sums(&[1000, 10000], v);
        v.chunks_exact_mut(2).zip([5, 6, 7].iter()).for_each(|(chunk, x)| chunk[1] += *x);
    }
    /// This panics
    pub fn no_width(v: &mut Vec<u64>) {
        let width = v.len() - 5;
        for chunk in v.chunks_mut(width) {
            chunk[0] = 0;
        }
    }
    /// `map` with a closure that changes what it captured, then `collect`: a loop
    pub fn collected(v: &mut Vec<u64>) {
        let mut at = 100;
        let starts: Vec<u64> = v
            .iter()
            .map(|x| {
                let start = at;
                at += *x;
                start
            })
            .collect();
        v.push(starts[4]);
        v.push(starts.len() as u64);
        v.push(at);
    }
    /// The elements are mutable borrows
    pub fn collected_pieces(v: &mut Vec<u64>) {
        fn cut<'a>(mut rest: &'a mut [u64], sizes: &[usize]) -> Vec<&'a mut [u64]> {
            (0..sizes.len())
                .map(|i| {
                    let (piece, tail) = std::mem::take(&mut rest).split_at_mut(sizes[i]);
                    rest = tail;
                    piece
                })
                .collect()
        }
        let mut n = 10;
        for piece in cut(v, &[2, 0, 1, 1]) {
            if !piece.is_empty() {
                piece[0] += n;
            }
            n += 10;
        }
    }
    pub fn collected_in_loop(v: &mut Vec<u64>) {
        let (mut n, mut left) = (0, 3);
        while left > 0 {
            left -= 1;
            let twice: Vec<u64> = v
                .iter_mut()
                .map(|x| {
                    n += 1;
                    *x += n;
                    *x * 2
                })
                .collect();
            v[left] = twice[left + 1];
        }
    }
    /// Closures which generic functions call
    pub fn passed_on(v: &mut Vec<u64>) {
        fn visit(xs: &[u64], start: usize, f: &mut impl FnMut(usize, u64) -> bool) -> usize {
            let mut i = start;
            while i < xs.len() {
                if !f(i, xs[i]) {
                    return i;
                }
                i += 1;
            }
            100
        }
        fn scan(xs: &[u64], mut f: impl FnMut(usize, u64) -> bool) -> (usize, usize) {
            let a = visit(xs, 2, &mut f);
            (a, visit(xs, 0, &mut f))
        }
        let (mut last, mut sum) = (10, 0);
        let (a, b) = scan(v, |i, x| {
            last = i as u64;
            sum += x;
            sum != 15
        });
        v.push(last);
        v.push(sum);
        v.push(a as u64);
        v.push(b as u64);
    }
    pub fn two_passed(v: &mut Vec<u64>) {
        fn both(xs: &mut [u64], mut f: impl FnMut(&mut u64), mut g: impl FnMut(u64) -> u64) {
            for x in xs.iter_mut() {
                f(x);
                *x += g(*x);
            }
            f(&mut xs[0]);
        }
        let (mut n, mut m) = (0, 1);
        both(
            v,
            |x| {
                n += 1;
                *x += 10 * n;
            },
            |x| {
                m += x;
                m
            },
        );
        v.push(n);
        v.push(m);
    }
    /// The function returns a borrow, and the caller writes through it
    pub fn passed_slot(v: &mut Vec<u64>) {
        fn slot(rows: &mut [u64], mut f: impl FnMut(&u64) -> bool) -> Option<&mut u64> {
            for r in rows {
                if f(r) {
                    return Some(r);
                }
            }
            None
        }
        let mut n = 0;
        if let Some(r) = slot(v, |x| {
            n += 1;
            *x == 4
        }) {
            *r = 50;
        }
        v.push(n);
        let mut m = 0;
        if let Some(r) = slot(v, |x| {
            m += 1;
            *x == 77
        }) {
            *r = 60;
        }
        v.push(m);
    }
    pub fn passed_borrow(v: &mut Vec<u64>) {
        fn until(xs: &[u64], mut f: impl FnMut(u64) -> Option<u64>) -> Option<u64> {
            let mut all = 0;
            for &x in xs {
                all += f(x)?;
            }
            Some(all)
        }
        fn thrice(xs: &[u64], mut f: impl FnMut(u64) -> Option<u64>) -> u64 {
            let a = until(xs, &mut f).unwrap_or(7);
            let b = until(&xs[1..], |x| f(x + 1)).unwrap_or(8);
            a * 100 + b
        }
        let mut n = 0;
        let mut add = |x: u64| {
            if x == 6 {
                return None;
            }
            n += x;
            Some(n)
        };
        let a = until(v, &mut add).unwrap_or(9);
        let b = thrice(v, &mut add);
        v.push(a);
        v.push(b);
        v.push(n);
    }
    pub fn chars(v: &mut Vec<u64>) {
        fn of(b: u8) -> char {
            b as char
        }
        fn parts(c: char) -> (u8, i8, u32, u16) {
            (c as u8, c as i8, c as u32, c as u16)
        }
        for c in [of(v[0] as u8 + 100), of(v[1] as u8 + 200), '\u{1F6F0}'] {
            let (a, b, c, d) = parts(c);
            v.push(a as u64);
            v.push((b < 0) as u64);
            v.push(c as u64);
            v.push(d as u64);
        }
    }
    pub fn passed_dyn(v: &mut Vec<u64>) {
        fn ask(x: u64, f: &mut dyn FnMut(u64) -> bool) -> bool {
            f(x) && f(100)
        }
        fn count(xs: &[u64], f: &mut dyn FnMut(u64) -> bool) -> u64 {
            let mut n = 0;
            for &x in xs {
                if f(x) || ask(x + 1, f) {
                    n += 1;
                }
            }
            n
        }
        let mut sum = 0;
        let mut add = |x| {
            sum = sum * 2 + x;
            x > 3
        };
        let a = count(v, &mut add);
        let b = count(&v[2..], &mut add);
        add(1000);
        v.push(a);
        v.push(b);
        v.push(sum);
    }
    /// A loop over an array of constant strings, inside another loop
    pub fn escapes(v: &mut Vec<u64>) {
        fn decode(bytes: &[u8], out: &mut Vec<u64>) {
            let mut at = 0;
            while at < bytes.len() {
                let mut byte = bytes[at];
                if byte == b'%' {
                    for (name, decoded) in [(b"%[a]".as_slice(), b','), (b"%[bc]", b'{')] {
                        if bytes[at..].starts_with(name) {
                            byte = decoded;
                            at += name.len() - 1;
                            break;
                        }
                    }
                }
                out.push(byte as u64);
                at += 1;
            }
        }
        decode(b"x%[bc]%y%[a]%[a", v);
    }
    /// A trait which a structure with mutable borrows implements
    pub fn sinks(v: &mut Vec<u64>) {
        trait Sink {
            fn put(&mut self, x: u64);
            fn full(&mut self) -> bool;
        }
        struct Writer<'a> {
            rows: &'a mut [u64],
            next: usize,
            sum: &'a mut u64,
            last: Option<&'a mut u64>,
        }
        impl Writer<'_> {
            fn add(&mut self, x: u64) {
                *self.sum += x;
            }
        }
        impl Sink for Writer<'_> {
            fn put(&mut self, x: u64) {
                self.rows[self.next] = x;
                self.next += 1;
                self.add(x);
                if let Some(last) = &mut self.last {
                    **last = x;
                }
            }
            fn full(&mut self) -> bool {
                self.add(1000);
                self.next == self.rows.len()
            }
        }
        fn fill<S: Sink>(sink: &mut S, xs: &[u64]) -> usize {
            let mut n = 0;
            for &x in xs {
                if sink.full() {
                    return n;
                }
                sink.put(x);
                n += 1;
            }
            100
        }
        let (mut sum, mut last) = (0, 0);
        let mut w = Writer { rows: &mut v[..4], next: 0, sum: &mut sum, last: Some(&mut last) };
        let a = fill(&mut w, &[10, 20, 30]);
        *w.sum += 5;
        let b = fill(&mut w, &[40, 50]);
        let next = w.next;
        v.push(sum);
        v.push(last);
        v.push((a * 1000 + b * 10 + next) as u64);
    }
    /// `as_deref_mut` on options which hold mutable borrows
    pub fn optional_outputs(v: &mut Vec<u64>) {
        fn put(out: Option<&mut Vec<u64>>, x: u64) {
            if let Some(out) = out {
                out.push(x);
            }
        }
        fn all(mut out: Option<&mut Vec<u64>>, last: &mut Option<u64>, xs: &[u64]) -> u64 {
            let mut n = 0;
            for &x in xs {
                if let Some(out) = out.as_deref_mut() {
                    out.push(x);
                    n += x;
                }
                put(out.as_deref_mut(), n);
                if x == 7 {
                    out = None;
                }
                *last = Some(x);
            }
            put(out, 90);
            n
        }
        let mut last = None;
        let a = all(Some(v), &mut last, &[5, 6]);
        let b = all(Some(v), &mut last, &[7, 8]);
        let c = all(None, &mut last, &[9]);
        v.push(a * 100 + b * 10 + c);
        v.push(last.unwrap_or(1));
    }
    /// Closures which get mutable borrows, and remainders in an index expression
    pub fn changed_in_place(v: &mut Vec<u64>) {
        fn change(rows: &mut [u64], mut f: impl FnMut(&mut u64)) {
            for r in rows {
                f(r);
            }
        }
        for i in 0..5 {
            v.push(i * 10);
        }
        let x = v[1];
        change(v, |r| *r += x);
        change(v, |r| *r *= 2);
        for c in v.chunks_mut(2) {
            c[c.len() - 1] = c[0] % 7;
        }
    }
    /// Loops which leave early, and later loops over what they changed
    pub fn after_exits(v: &mut Vec<u64>) {
        fn copy(a: &mut [u64], b: &mut [u64], stop: u64) -> u64 {
            let mut it = b.iter_mut();
            for x in a.iter_mut() {
                let Some(y) = it.next() else {
                    return *x;
                };
                *y = *x + 5;
                *x = 1;
                if *y == stop {
                    return 90;
                }
            }
            for i in 0..2 {
                b[i] += 16;
            }
            for (i, (x, y)) in a.iter_mut().zip(b.iter_mut()).enumerate() {
                if *y == stop {
                    if i == 1 {
                        break;
                    }
                    return 91;
                }
                *x += *y;
                *y = 2;
            }
            7
        }
        for (n, stop) in [(3, 0), (2, 0), (3, 13), (3, 28), (3, 29), (3, 30)] {
            let mut a = [7, 8, 9];
            let mut b = [0, 0, 0];
            let r = copy(&mut a, &mut b[..n], stop);
            v.push(r);
            for x in a {
                v.push(x);
            }
            for x in b {
                v.push(x);
            }
        }
    }
    /// Loops with two exits which change an item of the loop around them
    pub fn outer_items(v: &mut Vec<u64>) {
        fn fold(a: &mut [u64], b: &[u64], c: &mut [u64], stop: u64) {
            for x in c.iter_mut() {
                for (y, z) in b.iter().zip(a.iter_mut()) {
                    if *y == stop {
                        break;
                    }
                    *x = *x * 2 + *y;
                    *z += *x;
                }
                let mut o = Some(&mut a[..]);
                if let Some(p) = o.as_deref_mut() {
                    p[1] += 100;
                }
                for i in 0..2 {
                    a[i] += *x;
                }
            }
        }
        for stop in [0, 5, 6] {
            let mut a = [1, 2, 3];
            let mut c = [4, 9];
            fold(&mut a, &[5, 6], &mut c, stop);
            for x in a {
                v.push(x);
            }
            for x in c {
                v.push(x);
            }
        }
    }
    /// Branches of which only one writes, and loops inside of a loop over borrows
    pub fn branches_in_loops(v: &mut Vec<u64>) {
        fn branches(a: &mut [u64], b: &mut [u64]) {
            for z in b.iter_mut() {
                let mut o = Some(&mut a[..]);
                if let Some(p) = o.as_deref_mut() {
                    if *z % 2 == 1 {
                        p[1] += *z;
                    } else {
                        *z = p[1];
                    }
                }
                a[0] += a[1];
            }
        }
        fn largest(rows: &[(Vec<u64>, Option<&[u64]>)], stop: u64) -> Result<u64, usize> {
            let mut max = 0;
            for row in rows {
                for (i, &x) in row.0.iter().enumerate() {
                    if x == stop {
                        return Err(i);
                    }
                    if x > max {
                        max = x;
                    }
                }
            }
            Ok(max)
        }
        let mut a = [1, 2];
        let mut b = [3, 4, 5];
        branches(&mut a, &mut b);
        for x in a {
            v.push(x);
        }
        for x in b {
            v.push(x);
        }
        let mut rows = Vec::new();
        for i in 0..3 {
            let mut row = Vec::new();
            row.push(i);
            row.push(10 - i);
            rows.push((row, None));
        }
        for stop in [0, 9, 20] {
            v.push(match largest(&rows, stop) {
                Ok(x) => 100 + x,
                Err(i) => i as u64,
            });
        }
    }
    /// A structure of which one branch moves a field out
    pub fn partly_moved(v: &mut Vec<u64>) {
        struct Written {
            rows: Vec<u64>,
            slots: Vec<u64>,
        }
        fn collect(results: Vec<Written>, header: u64) -> (Vec<u64>, u64) {
            let mut table = Vec::new();
            let mut sum = 0;
            for written in results {
                if written.slots.len() as u64 > header {
                    table.extend(written.rows);
                }
                for slot in written.slots {
                    sum = sum * 10 + slot;
                }
            }
            (table, sum)
        }
        for header in 0..3 {
            let mut results = Vec::new();
            for i in 0..3u64 {
                let mut rows = Vec::new();
                rows.push(i + 20);
                let mut slots = Vec::new();
                for j in 0..i {
                    slots.push(j + 1);
                }
                results.push(Written { rows, slots });
            }
            let (table, sum) = collect(results, header);
            for x in table {
                v.push(x);
            }
            v.push(sum);
        }
    }

    /// What the callbacks write to each of their arguments
    pub fn callbacks_with_mut_args(v: &mut Vec<u64>) {
        struct Region<'a> {
            rows: &'a mut [u64],
            start: usize,
        }
        fn shift(x: &mut u64, y: &mut u64) {
            *x = *x * 10 + *y;
            *y += 1;
        }
        fn copy(to: &mut [u64], from: &[u64]) {
            to[1] = to[0];
            to[0] = from[0];
        }
        fn both(x: &mut u64, y: &mut u64, f: impl Fn(&mut u64, &mut u64)) {
            f(x, y);
            f(y, x);
        }
        fn on_rows(rows: &mut [u64], from: &[u64], f: impl Fn(&mut [u64], &[u64])) {
            f(rows, from);
            f(rows, &from[1..]);
        }
        fn pair(x: &mut u64, f: impl Fn(&mut u64) -> (u64, u64)) -> u64 {
            let (a, b) = f(x);
            a * 10 + b
        }
        fn fill<'a>(region: Region<'a>, f: impl FnOnce(Region<'a>) -> Region<'a>) -> usize {
            let region = f(region);
            region.rows[0] += 7;
            region.start
        }
        let mut x = 1;
        let mut y = 2;
        both(&mut x, &mut y, shift);
        both(&mut x, &mut y, |a, b| {
            *a += 3;
            core::mem::swap(a, b)
        });
        let mut rows = [4, 5];
        on_rows(&mut rows, &[8, 9], copy);
        let mut z = 3;
        let p = pair(&mut z, |a| {
            *a = 6;
            (1, 2)
        });
        let start = fill(Region { rows: &mut rows, start: 1 }, |region| {
            region.rows[region.start] = 30;
            Region { rows: region.rows, start: 0 }
        });
        v.push(x);
        v.push(y);
        v.push(rows[0]);
        v.push(rows[1]);
        v.push(z);
        v.push(p);
        v.push(start as u64);
    }

    /// A loop over structures, with an iterator over what they borrow
    pub fn iterators_over_fields(v: &mut Vec<u64>) {
        struct Hit<'a> {
            name: &'a [u64],
            key: u64,
        }
        fn number(hits: &mut [Hit<'_>]) {
            for hit in hits {
                let mut it = hit.name.iter();
                it.next();
                if let Some(&x) = it.next() {
                    hit.key = x * 10;
                }
                if let Some(at) = hit.name.iter().position(|&x| x == 3) {
                    hit.key += at as u64 + 1;
                    hit.name = &hit.name[at..];
                }
            }
        }
        let names = [1, 2, 3, 4, 5, 3];
        let mut hits = [
            Hit { name: &names[..], key: 7 },
            Hit { name: &names[4..], key: 7 },
            Hit { name: &names[..1], key: 7 },
        ];
        number(&mut hits);
        for hit in &hits {
            v.push(hit.key);
            v.push(hit.name.len() as u64);
            v.push(hit.name[0]);
        }
    }
}
