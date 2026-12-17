//@ [!lean] skip

// Self and Item each need a distinct Copy field in the generated Lean structure.
pub trait Container: Copy {
    type Item: Copy;
}

impl Container for u64 {
    type Item = u8;
}
