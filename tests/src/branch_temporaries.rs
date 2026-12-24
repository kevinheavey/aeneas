//@ [!lean] skip
//! Only one branch reads through a reference from inside another one.
pub struct Name<'l>(pub &'l [u8]);
pub struct File<'l> {
    pub size: u32,
    pub name: Name<'l>,
}

pub fn large(files: &[&File<'_>], i: usize, seen: &mut Vec<u32>) {
    if i > 3 {
        seen.push(files[i].size);
    }
    seen.push(3);
}

pub fn either(files: &[&File<'_>], i: usize, j: usize) -> u32 {
    let size = if i < j {
        files[i].size ^ 1
    } else {
        files[j].size
    };
    size & 7
}
