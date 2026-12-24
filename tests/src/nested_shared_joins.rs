//@ [!lean] skip
//@ [lean] aeneas-args=-strict-joins
//@ [lean] aeneas-args=-filter-trait-methods
//! Joins of values which are borrowed from inside other shared borrows

pub mod matched_option {
    pub fn src(c: &[u8]) -> usize { c.len() }
    pub fn f<'l>(causes: &[(&'l [u8], u32)], b: bool) -> usize {
        let x = match causes.get(0) { Some(c) => src(c.0), None => 0 };
        if b { x } else { 1 }
    }
}

pub mod loop_over_enum {
    pub fn note(_o: &u8) {}
    pub enum S<'l> { A(&'l [u8]), C }
    pub fn f<'l>(syms: &[S<'l>], n: usize, b: bool, why: &mut Vec<&'l [u8]>) {
        let mut i = 0;
        while i < n { let s = &syms[i]; i += 1; match *s { S::A(name) => { if b { note(&0); } why.push(name); } S::C => {} } }
    }
}

pub mod branch_with_references {
    #[derive(Clone, Copy)]
    pub struct E<'t> { pub k: &'t u8, pub n: usize }
    pub fn note(_o: &u8, _e: &E<'_>) {}
    pub fn order<'a>(l: &'a (u8, u8)) -> &'a u8 { &l.0 }
    pub fn dup(e: E<'_>) -> bool { e.n > 1 }
    pub enum S<'l> { A(&'l [u8]), B(&'l [u8]), C }
    pub fn rows<'l, 't>(l: &(u8, u8), syms: &[S<'l>], ents: &[Option<E<'t>>], n: usize, out: &mut Vec<E<'t>>, why: &mut Vec<&'l [u8]>) {
        let mut i = 0;
        while i < n {
            let (s, e) = (&syms[i], ents[i]); i += 1;
            match *s {
                S::A(name) => {
                    let Some(e) = e else { continue };
                    if dup(e) { let r = E { k: e.k, n: 0 }; note(order(l), &r); }
                    out.push(e); why.push(name);
                }
                S::B(_) | S::C => {}
            }
        }
    }
}

pub mod copied_from_a_slice {
    #[derive(Clone, Copy)]
    pub struct E<'t> { pub k: &'t u8, pub n: usize }
    pub fn note(_o: &u8) {}
    pub fn f<'t>(es: &[Option<E<'t>>], n: usize, b: bool, out: &mut Vec<E<'t>>) { let mut i = 0; while i < n { let e = es[i]; i += 1; if let Some(e) = e { if b { note(&0); } out.push(e); } } }
}

pub mod closure_in_a_loop {
    pub fn src(l: &u8, c: &[u8]) -> Option<u8> { if *l > 0 { c.first().copied() } else { None } }
    pub enum W { F(usize), G }
    pub fn f<'l>(causes: &mut Vec<(&'l [u8], W)>, l: &u8, n: usize, out: &mut Vec<u8>) {
        let mut i = 0;
        while i < n {
            let v = causes.get(i).and_then(|c| src(l, c.0)).unwrap_or_else(|| 0);
            out.push(v); i += 1;
        }
    }
}

pub mod iterator_with_elided_lifetimes {
    pub struct P { pub s: Option<u32> }
    pub struct T { pub v: Vec<P> }
    impl T { pub fn f(&self, _e: &u8) -> impl Iterator<Item = u32> + '_ { self.v.iter().map(|p| p.s.unwrap_or(0)) } }
}

pub mod loan_without_borrows {
    pub fn sel(c: &mut Vec<usize>, a: &[&[u8]]) { c.push(a.len()) }
    pub fn f<'l, M: Fn(usize) -> Option<(&'l [&'l [u8]], usize)>>(c: &mut Vec<usize>, m: &M, n: usize) -> usize { let mut i = 0; while i < n { if let Some((s, _)) = m(i) { sel(c, s); } i += 1; } c.len() }
}

pub mod copies_of_an_enum {
    #[derive(Clone, Copy)]
    pub enum Rel<'l> { Full(&'l [u64]), Compact(&'l [u32]) }
    impl<'l> Rel<'l> { pub fn len(self) -> usize { match self { Rel::Full(x) => x.len(), Rel::Compact(x) => x.len() } } }
    pub fn read<'l>(d: &'l [u64], t: &u32) -> Result<Rel<'l>, ()> { if *t == 0 { Err(()) } else { Ok(Rel::Full(d)) } }
    pub fn f<'l>(d: &'l [u64], g: bool) -> Result<usize, ()> {
        let rows = read(d, &1)?;
        let c = rows.len();
        let mut n = 0;
        if g { n += c; }
        Ok(n + rows.len())
    }
}

pub mod comparison_with_an_element {
    pub struct Table<'a> { pub names: Vec<&'a [u8]> }
    fn pick<'a, 'l: 'a>(t: &Table<'l>, s: &'a [u8]) -> &'a [u8] { if s.len() > 8 { s } else { t.names[0] } }
    pub fn or<'a>(t: &Table<'a>, all: bool) -> Option<&'a [u8]> {
        let g = &t.names[1];
        let name = pick(t, *g);
        (all || name == *g).then_some(name)
    }
}

pub mod choice_between_borrows {
    pub struct Table<'l> { pub names: Vec<&'l [u8]> }
    pub fn or<'a, 'l: 'a>(t: &Table<'l>, s: &'a [u8], all: bool) -> Option<&'a [u8]> {
        let name = if t.names.is_empty() { s } else { t.names[0] };
        if all || name.len() == s.len() { Some(name) } else { None }
    }
}
