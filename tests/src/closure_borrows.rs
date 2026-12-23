//@ [!lean] skip
//! Closures which keep, receive or return borrows. Charon gives each lifetime of
//! a closure signature its own parameter: we have to recover how they relate.
#![feature(register_tool)]
#![register_tool(verify)]

pub struct Entry {
    pub values: Vec<u32>,
    pub count: u32,
}

pub struct View<'l> {
    pub values: &'l [u32],
}

// The output borrows from the argument

pub fn first(x: Option<&[u32]>) -> Option<&u32> {
    x.and_then(|values| values.first())
}

pub fn lookup(entry: Option<&Entry>, i: usize) -> Option<&u32> {
    entry.and_then(|entry| entry.values.get(i))
}

/// The output borrows from below the argument
pub fn first_of_view<'l>(views: &[View<'l>], i: usize) -> Option<&'l u32> {
    views.get(i).and_then(|view| view.values.first())
}

pub fn all_values(entries: &[Entry]) -> Vec<&Vec<u32>> {
    entries.iter().map(|entry| &entry.values).collect()
}

/// The output borrows from a captured value
pub fn pick<'a>(values: &'a [u32], ids: &[usize]) -> Vec<&'a u32> {
    ids.iter().map(|i| &values[*i]).collect()
}

// The signature of the callee has a higher-ranked closure, whose lifetimes are
// related to the free ones

#[verify::opaque]
pub fn par_map<'a, T, R>(items: &'a [T], f: impl Fn(&'a T) -> R) -> Vec<R> {
    items.iter().map(f).collect()
}

pub fn prefixes<'a>(lists: &'a [Vec<u32>], ids: &[u32]) -> Vec<&'a [u32]> {
    par_map(lists, |list| &list[..ids.len()])
}

pub struct Arena<'l> {
    pub data: &'l [u32],
    pub next: usize,
}

impl<'l> Arena<'l> {
    pub fn alloc(&mut self) -> &'l u32 {
        self.next += 1;
        &self.data[self.next - 1]
    }

    #[verify::opaque]
    pub fn zeroed(&mut self, _len: usize) -> &'l mut [u32] {
        unimplemented!()
    }
}

pub fn with_arena<'l, R>(data: &'l [u32], f: impl FnOnce(&mut Arena<'l>) -> R) -> R {
    let mut arena = Arena { data, next: 0 };
    f(&mut arena)
}

pub fn second(data: &[u32]) -> &u32 {
    with_arena(data, |arena| {
        arena.alloc();
        arena.alloc()
    })
}

pub fn fill<'l>(data: &'l [u32], values: &[u32]) -> &'l mut [u32] {
    let slots = with_arena(data, |arena| arena.zeroed(values.len()));
    let mut i = 0;
    while i < values.len() {
        slots[i] = values[i];
        i += 1;
    }
    slots
}

pub struct Work<'s> {
    pub data: &'s [u32],
}

#[derive(Clone, Copy)]
pub struct Scope<'b, 's>(&'b Work<'s>);

impl<'s> Scope<'_, 's> {
    #[verify::opaque]
    pub fn spawn(self, f: impl FnOnce(u32, Scope<'_, 's>) + 's) {
        f(1, Scope(self.0))
    }

    pub fn list(self) -> &'s [u32] {
        self.0.data
    }
}

pub fn scope<'s, R>(data: &'s [u32], f: impl FnOnce(u32, Scope<'_, 's>) -> R) -> R {
    f(0, Scope(&Work { data }))
}

pub fn data_of_scope(data: &[u32]) -> &[u32] {
    scope(data, |_, scope| scope.list())
}

/// Tasks which keep borrows, and spawn other tasks
pub fn spawn_all(data: &[u32], lists: &[Vec<u32>]) {
    fn go<'s>(scope: Scope<'_, 's>, data: &'s [u32], batch: Vec<u32>) {
        let mut i = 0;
        while i < batch.len() {
            let rest = batch.clone();
            scope.spawn(move |_, scope| {
                let _ = data.len() + rest.len() + scope.list().len();
            });
            i += 1;
        }
    }
    scope(data, |_, scope| {
        for list in lists {
            let batch = list.to_vec();
            scope.spawn(move |_, scope| go(scope, data, batch));
        }
    })
}

// Mutable borrows: we inline the closure

/// The output is a mutable borrow
pub fn push_at(lists: &mut Option<Vec<Vec<u32>>>, i: usize) {
    let output = lists.as_mut().map(|lists| &mut lists[i]);
    if let Some(output) = output {
        output.push(1);
    }
}

pub fn count_of(entry: Option<&mut Entry>) -> Option<&mut u32> {
    entry.map(|entry| &mut entry.count)
}

/// The argument is a mutable borrow
pub fn increment(x: Option<&mut u32>) {
    x.map(|x| {
        *x += 1;
    });
}

/// The closure captures mutable borrows
pub fn record(x: Option<u32>, log: &mut Vec<u32>) -> (Option<u32>, bool) {
    let mut seen = false;
    let result = x.map(|x| {
        if x == 0 {
            return 5;
        }
        seen = true;
        log.push(x);
        x
    });
    (result, seen)
}

pub fn choose(entry: Option<&mut Entry>, i: usize) {
    let output = entry.and_then(|entry| {
        if i == 0 {
            Some(&mut entry.count)
        } else {
            entry.values.get_mut(i)
        }
    });
    if let Some(output) = output {
        *output = 1;
    }
}

pub struct Names<'l> {
    pub first: &'l [u8],
    pub len: usize,
}

pub struct Hint {
    pub name: &'static [u8],
    pub used: bool,
}

impl<'l> Names<'l> {
    pub fn set(&mut self, name: &'l [u8]) -> usize {
        self.first = name;
        self.len += 1;
        self.len
    }
}

/// The closure stores a captured borrow behind another one
pub fn intern<'l>(names: &mut Names<'l>, hint: Hint) -> Option<usize> {
    hint.used.then(|| names.set(hint.name))
}
