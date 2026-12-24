//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//@ [lean] aeneas-args=-filter-trait-methods
//! Loops which update values that contain shared borrows

/// A method writes through a mutable borrow in a structure.
pub mod recorder {
    pub struct Names<'l> {
        pub names: Vec<&'l [u8]>,
        pub last: usize,
    }
    pub struct Recorder<'s, 'l> {
        pub names: &'s mut Names<'l>,
    }
    impl Recorder<'_, '_> {
        pub fn record(&mut self, k: usize) {
            if k > 3 {
                self.names.last = k;
            }
        }
    }
}

/// A loop moves elements which contain shared borrows.
pub mod split {
    #[derive(Clone, Copy)]
    pub struct Entry<'t> {
        pub name: &'t u8,
        pub late: bool,
    }
    pub fn take_late<'t>(queue: &mut Vec<Entry<'t>>) -> Vec<Entry<'t>> {
        let mut late = Vec::new();
        let mut kept = 0;
        for index in 0..queue.len() {
            let entry = queue[index];
            if entry.late {
                late.push(entry);
            } else {
                queue[kept] = entry;
                kept += 1;
            }
        }
        queue.truncate(kept);
        late
    }
}

/// Loops over the fields of a structure of borrows.
pub mod drain {
    pub struct Names<'l> {
        pub names: Vec<&'l [u8]>,
        pub count: usize,
    }
    impl Names<'_> {
        pub fn done(&self) -> bool {
            self.count > 9
        }
    }
    pub struct State<'s, 'r, 'l> {
        pub queue: &'s mut Vec<&'l [u8]>,
        pub names: &'s mut Names<'l>,
        pub shared: Option<&'r Vec<&'l [u8]>>,
    }
    pub fn step(names: &mut Names<'_>, _queue: &mut Vec<&[u8]>, i: usize) {
        names.count = i;
    }
    pub fn settle(state: &mut State<'_, '_, '_>, head: &mut usize) {
        let State { queue, names, .. } = state;
        while *head < queue.len() && !names.done() {
            step(names, queue, *head);
            *head += 1;
        }
    }
    pub fn settle_owned(mut state: State<'_, '_, '_>, head: &mut usize) {
        let State { queue, names, .. } = &mut state;
        while *head < queue.len() && !names.done() {
            step(names, queue, *head);
            *head += 1;
        }
    }
    /// Every pass builds the structure from the same borrows.
    pub fn drain<'l>(mut state: State<'_, '_, 'l>, late: Vec<&'l [u8]>) {
        let State { shared, .. } = state;
        let State { queue, names, .. } = &mut state;
        let mut head = 0;
        for entry in late {
            if names.done() {
                break;
            }
            queue.push(entry);
            let state = State { queue, names, shared };
            settle_owned(state, &mut head);
        }
    }
}
