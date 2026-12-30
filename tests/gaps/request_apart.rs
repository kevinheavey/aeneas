pub struct Slots<'s> { names: &'s [u32] }
pub struct Request<'a, 's> { pub slots: &'a Slots<'s>, pub own: Slots<'s>, pub globals: &'a mut Vec<u64> }
pub struct Resolved<'s> { own: Slots<'s>, at: u64 }
pub fn resolve<'s>(request: Request<'_, 's>) -> Result<Resolved<'s>, u8> {
    let Request { slots, own, globals } = request;
    globals.push(slots.names.len() as u64);
    Ok(Resolved { own, at: 3 })
}
