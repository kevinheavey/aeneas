pub struct Job { pub at: u64 }
#[derive(Clone, Copy)] pub struct Inputs<'a> { pub names: &'a [&'a [u8]] }
pub struct State<'s, 'a> { pub seen: Vec<&'s [u8]>, pub proof: Option<&'s Inputs<'a>> }
pub struct Work<'s, 'a> { pub list: Vec<u64>, pub state: State<'s, 'a> }
fn jobs(n: u64, mut each: impl FnMut(Job) -> Result<(), u32>) -> Result<(), u32> { if n > 3 { each(Job { at: n })?; } Ok(()) }
#[inline(never)] fn section<'s, 'a>(inputs: &'s Inputs<'a>, job: &Job, work: &mut Work<'s, 'a>, debug: bool) -> Result<(), u32> {
    let Work { list, state } = work;
    if debug { return Ok(()); }
    let Some(&name) = inputs.names.get(job.at as usize) else { return Err(1) };
    state.seen.push(name); state.proof = Some(inputs); list.push(job.at); Ok(())
}
pub fn single(n: u64, inputs: &Inputs<'_>, debug: bool) -> Result<Vec<u64>, u32> {
    let mut work = Work { list: Vec::new(), state: State { seen: Vec::new(), proof: None } };
    jobs(n, |job| section(inputs, &job, &mut work, debug))?;
    Ok(work.list)
}
