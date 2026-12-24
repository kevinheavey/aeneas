//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins
//! Conditions that skip the rest of the body of a loop, and a `?` that leaves it.
pub struct Queue {
    pub items: Vec<(u64, u32, usize)>,
    pub done: Vec<u64>,
}
#[derive(Clone, Copy, PartialEq)]
pub struct Visit {
    pub group: u32,
    pub place: u32,
}
impl Queue {
    #[inline(never)]
    pub fn take(&mut self) -> Option<(Visit, u32, usize)> {
        let (a, b, c) = self.items.pop()?;
        Some((
            Visit {
                group: a as u32,
                place: b,
            },
            b,
            c,
        ))
    }
    #[inline(never)]
    pub fn step(&mut self, visit: Visit, at: usize) -> Result<bool, u32> {
        if at > 9 {
            return Err(3);
        }
        self.done.push(visit.group as u64);
        Ok(true)
    }
}
pub fn drain(queue: &mut Queue, live: &[bool], small: bool) -> Result<u64, u32> {
    let mut seen = 0u64;
    while let Some((visit, sweep, at)) = queue.take() {
        if !live[at] && !small {
            continue;
        }
        if live[at] && sweep > 3 {
            queue.done.clear();
            continue;
        }
        if visit.group > 3 && (small || sweep == 2) {
            if queue.done.len() > 4 {
                queue.done.push(1);
            }
            continue;
        }
        if !small && (visit.place == 2 || (sweep == 4 && live[at])) {
            continue;
        }
        let extracted = queue.step(visit, at)?;
        if !extracted {
            continue;
        }
        if visit.place > sweep {
            seen ^= 1;
        }
    }
    Ok(seen)
}
