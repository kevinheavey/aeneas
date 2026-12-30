pub struct Named<'s> { pub root: Option<&'s str>, pub hash: &'s mut u64 }
  pub fn j5(n: &mut Named<'_>) { *n.hash = 1; }
