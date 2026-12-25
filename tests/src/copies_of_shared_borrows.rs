//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//! Copy a shared borrow out of a shared value in only one branch of an `if`:
//! the copy must not make the join of the branches lose the original.

pub struct Script {
    pub ranks: Vec<u32>,
}

pub struct Section {
    pub flags: u64,
}

pub fn marker(script: Option<&Script>, section: &Section) -> bool {
    script.is_some() && section.flags == 0
}

pub fn option(words: &Option<&[u32]>, wanted: bool, least: &usize) -> bool {
    wanted && !(words.is_some() && words.is_some_and(|w| w.len() > *least))
}

/// The closure captures the option by reference, and copies it for the inner
/// closure.
pub fn captured(last: Option<&u32>, script: Option<&Script>) -> bool {
    last.is_some_and(|last| {
        *last > 1
            && !(script.is_some() && script.is_some_and(|s| s.ranks.len() as u32 > *last))
    })
}

pub fn indexed(last: Option<&u32>, sections: &[Section], i: usize, script: Option<&Script>) -> bool {
    last.is_some_and(|last| {
        *last == 0
            && !(script.is_some() && script.is_some_and(|s| marker(Some(s), &sections[i])))
    })
}

pub enum Mode<'l> {
    Inactive,
    All(&'l u32),
    Dense(Box<Vec<&'l [u8]>>),
}

pub struct Tracking<'l>(pub Mode<'l>);

/// Expand a value which holds borrows in the branches of a `match`, after the
/// preparation of the join copied it.
pub fn active(tracking: &Tracking<'_>) -> bool {
    !matches!(tracking.0, Mode::Inactive)
}

fn requested(arg: &str) -> Option<usize> {
    if arg.len() > 3 { Some(arg.len()) } else { None }
}

/// Here no branch copies a value: the joins must not drop the loans of the
/// finished calls on one side only.
pub fn last_mode(args: &[&str], separate_value: impl Fn(&str) -> bool) -> usize {
    let Some(last) = args.iter().rposition(|arg| requested(arg).is_some()) else { return 0 };
    let mut mode = 0;
    let mut operand = false;
    for (at, arg) in args.iter().copied().enumerate() {
        if operand {
            operand = false;
        } else if arg.len() == 2 {
            break;
        } else {
            if let Some(request) = requested(arg) {
                mode = request;
            }
            operand = at != last && separate_value(arg);
        }
        if at == last {
            break;
        }
    }
    mode
}
