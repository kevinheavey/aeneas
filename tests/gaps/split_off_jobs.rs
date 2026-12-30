pub fn jobs<'t>(counts: &[usize], t: &'t mut [u32]) -> Vec<&'t mut [u32]> {
    let mut rest = &mut *t;
    counts.iter().filter_map(|&count| {
        let slots = rest.split_off_mut(..count).unwrap();
        (!slots.is_empty()).then_some(slots)
    }).collect()
}
