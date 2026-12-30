use std::collections::HashMap;
pub fn lower(a: &mut HashMap<u32, usize>, b: &mut HashMap<u32, usize>, index: usize) {
    for local in a.values_mut().chain(b.values_mut()) { if *local > index { *local -= 1; } }
}
