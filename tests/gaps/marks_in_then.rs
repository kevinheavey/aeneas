pub struct Marks<'a>(pub &'a [u32]);
pub fn make<'a>(files: &'a [u32], _script: Option<&u32>) -> Marks<'a> { Marks(files) }
pub fn start<'a>(files: &'a [u32], script: Option<&u32>, lld: bool, off: bool) -> Option<Marks<'a>> {
    off.then(|| make(files, if lld { None } else { script }))
}
