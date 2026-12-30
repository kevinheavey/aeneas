pub fn equals(n: &usize) -> impl Fn(usize) -> bool { let n = *n; move |m| m == n }
    pub fn both(n: &usize) -> impl Fn(usize) -> bool { let probe = equals(n); move |m| probe(m) }
