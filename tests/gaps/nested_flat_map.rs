pub struct Seed<'t> { pub local: Option<Vec<&'t usize>>, pub names: Vec<usize> }
pub fn ignore(seeds: &mut [Seed<'_>]) -> usize {
    let local = || seeds.iter().flat_map(|seed| seed.local.iter().flat_map(|entries| entries.iter()));
    let mut n = 0;
    for x in local() { n += **x; }
    n
}
