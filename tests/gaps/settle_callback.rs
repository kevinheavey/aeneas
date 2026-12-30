pub struct R { pub n: u32 }
pub fn settle(r: &mut R, mut layout: u32, mut relayout: impl FnMut(&mut R, u32) -> Result<u32, ()>) -> Result<u32, ()> {
    for _ in 0..16 {
        if layout == r.n { return Ok(layout); }
        layout = relayout(r, layout)?;
    }
    Err(())
}
