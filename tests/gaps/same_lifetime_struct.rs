pub struct T<'a> { pub r: usize, pub f: &'a mut u32, pub m: Vec<&'a u32> }
    pub fn ranked(t: &mut T<'_>) { t.r = 1; }
