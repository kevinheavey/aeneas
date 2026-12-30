pub fn moved(rows: Vec<(usize, &mut [Option<u64>])>, shift: &[u64]) -> Vec<(usize, u64)> {
    let by = |place: u64| shift.len() as u64 + place;
    rows.into_iter().flat_map(|(object, row)| {
        row.iter_mut().enumerate().filter_map(move |(i, slot)| {
            let place = slot.as_mut().filter(|place| **place > 8)?;
            let before = *place;
            *place += by(before);
            Some((object + i, before))
        })
    }).collect()
}
