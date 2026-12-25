//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Charon copies the code after an inner loop into the exits of this loop. The
//! copies use the same variables, but share no values: what a copy consumes
//! doesn't have to move behind the loop.

pub struct Change {
    pub ordinal: u32,
    pub words: [u32; 3],
    pub mask: u32,
}

pub struct Blob<'a> {
    pub offsets: &'a [usize],
}

impl Blob<'_> {
    pub fn field(&self, i: usize) -> Option<usize> {
        self.offsets.get(i).copied()
    }
}

fn changes(b: &[u32]) -> Option<Vec<Change>> {
    let c = *b.first()?;
    let mut v = Vec::new();
    v.push(Change { ordinal: c, words: [c, 1, 2], mask: c });
    v.push(Change { ordinal: 1, words: [3, c, 4], mask: 7 });
    Some(v)
}

/// The push into `fields` borrows the vector before it evaluates its argument.
pub fn one_loop(b: &[u32], offsets: &[usize], todo: Vec<usize>, skip: &[bool]) -> Option<(Vec<(usize, u32)>, Vec<usize>)> {
    let blob = Blob { offsets };
    let mut checks = Vec::new();
    let mut fields = Vec::new();
    for i in todo {
        if !*skip.get(i)? {
            let change = changes(b)?.pop()?;
            let at = (change.ordinal as usize).checked_mul(24)?;
            for (i, word) in change.words.into_iter().enumerate() {
                if change.mask & (1 << i) != 0 {
                    checks.push((at.checked_add(i * 4)?, word));
                }
            }
        }
        fields.push(blob.field(i)?);
    }
    Some((checks, fields))
}

/// The same with one more loop in between
pub fn two_loops(b: &[u32], offsets: &[usize], todo: Vec<usize>, skip: &[bool]) -> Option<(Vec<(usize, u32)>, Vec<usize>)> {
    let blob = Blob { offsets };
    let mut checks = Vec::new();
    let mut fields = Vec::new();
    for i in todo {
        if !*skip.get(i)? {
            for change in changes(b)? {
                let at = (change.ordinal as usize).checked_mul(24)?;
                for (i, word) in change.words.into_iter().enumerate() {
                    if change.mask & (1 << i) != 0 {
                        checks.push((at.checked_add(i * 4)?, word));
                    }
                }
            }
        }
        fields.push(blob.field(i)?);
    }
    Some((checks, fields))
}
