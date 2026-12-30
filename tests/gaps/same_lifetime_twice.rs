pub struct Request<'a> { other: &'a &'a [u32], secs: &'a mut u32 }
pub fn root(request: Request<'_>) -> usize { 0 }
