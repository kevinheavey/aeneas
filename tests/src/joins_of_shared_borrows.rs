//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Joins of values with shared borrows, some of which ended.

pub mod j1 {
    use std::collections::HashSet;
    pub struct Lto { generated: Vec<usize>, clean: bool, names: Vec<u32> }
    impl Lto { pub fn has(&self, name: &str) -> bool { self.names.contains(&(name.len() as u32)) } pub fn invalidate(&mut self) { self.clean = false; } }
    pub struct Symbol<'a> { name: &'a str, local: bool }
    impl<'a> Symbol<'a> { fn is_local(&self) -> bool { self.local } }
    pub struct Object<'a> { symbols: Vec<Symbol<'a>>, comdats: Vec<&'a str>, lazy: bool }
    pub struct Run<'r> { lto: Lto, offers: &'r [&'r [usize]] }
    fn parse<'a>(x: &'a str) -> Result<Object<'a>, u32> { Ok(Object { symbols: Vec::new(), comdats: vec![x], lazy: false }) }
    pub fn load<'a>(run: &mut Run<'_>, native: bool, x: &'a str) -> Result<Option<Object<'a>>, u32> {
        let object = if native {
            let mut object = parse(x)?;
            object.lazy = true;
            if !run.lto.generated.is_empty() && object.symbols.iter().any(|s| !s.is_local() && run.lto.has(s.name)) { run.lto.invalidate(); }
            Some(object)
        } else { None };
        Ok(object)
    }
    pub struct Known { needed: HashSet<usize>, referenced: Vec<usize> }
    pub struct Queue { ids: Vec<usize> }
    impl Queue { pub fn push(&mut self, x: &[u32], id: usize) { if x.len() > 1 { self.ids.push(id); } } }
    pub struct R2<'r> { lto: Lto, queue: Queue, order: Vec<u32>, cursor: usize, shared: &'r [u32], ready: bool }
    fn unresolved(k: (&Vec<usize>, &Lto), shared: &[u32], id: usize) -> bool { k.0.len() < id && shared.is_empty() && k.1.clean }
    pub fn choose(run: &mut R2<'_>, known: &mut Known, native: &Vec<usize>, names: &Lto, bitcode: Vec<usize>, fresh: Vec<usize>) {
        if run.ready {
            for &id in bitcode.iter().chain(&known.referenced[run.cursor..]).chain(&fresh) {
                let defined = run.lto.clean && run.lto.generated.contains(&id);
                if !defined && unresolved((native, names), run.shared, id) && known.needed.insert(id) { run.queue.push(&run.order, id); }
            }
            run.cursor = known.referenced.len();
        }
    }
    pub fn choose2(run: &mut R2<'_>, known: &mut Known, fresh: Vec<usize>) {
        for &id in fresh.iter() { if known.needed.insert(id) { run.queue.push(&run.order, id); } }
    }
}

pub mod j2 {
    use std::collections::HashSet;
    pub struct Global<'a> { name: &'a str, module: u32 }
    pub struct Object<'a> { globals: Vec<Global<'a>> }
    pub fn a<'a>(objects: &[Object<'a>], lazy: &mut HashSet<&'a str>) { for object in objects { for global in &object.globals { if global.module == 3 { lazy.remove(global.name); } } } }
    pub fn b<'a>(objects: &[Object<'a>], lazy: &mut HashSet<&'a str>) { for object in objects { for global in &object.globals { if global.module == 3 { lazy.remove(global.name); } } if lazy.is_empty() { break; } } }
    pub fn c<'a>(objects: &[Object<'a>], active: &[bool], lazy: &mut HashSet<&'a str>) { for (object, _) in objects.iter().zip(active).filter(|(_, a)| **a) { for global in &object.globals { lazy.remove(global.name); } } }
    pub fn d(objects: &[Object<'_>], active: &[bool]) -> usize { let mut n = 0; for (object, _) in objects.iter().zip(active).filter(|(_, a)| **a) { n += object.globals.len(); } n }
}

pub mod j3 {
    pub struct Global<'a> { name: &'a str }
    pub struct Object<'a> { globals: Vec<Global<'a>> }
    pub fn c1<'a>(objects: &[Object<'a>], active: &[bool], out: &mut Vec<&'a str>) { for (object, _) in objects.iter().zip(active) { for global in &object.globals { out.push(global.name); } } }
    pub fn c2<'a>(objects: &[Object<'a>], out: &mut Vec<&'a str>) { for object in objects.iter().filter(|a| a.globals.len() > 1) { for global in &object.globals { out.push(global.name); } } }
    pub fn c3<'a>(objects: &[Object<'a>], out: &mut Vec<&'a str>) { for object in objects.iter().filter(|a| a.globals.len() > 1) { out.push(object.globals[0].name); } }
    pub fn c4<'a>(objects: &[Object<'a>], out: &mut Vec<usize>) { for object in objects.iter().filter(|a| a.globals.len() > 1) { for global in &object.globals { out.push(global.name.len()); } } }
}

pub mod j4 {
    pub struct Global<'a> { name: &'a str }
    pub struct Object<'a> { globals: Vec<Global<'a>> }
    pub fn c<'a>(objects: &[Object<'a>], active: &[bool], out: &mut Vec<&'a str>) { for (object, _) in objects.iter().zip(active).filter(|(_, a)| **a) { for global in &object.globals { out.push(global.name); } } }
}

pub mod j5 {
    use std::collections::HashSet;
    pub struct Global<'a> { name: &'a str, module: u32 }
    pub struct Object<'a> { globals: Vec<Global<'a>> }
    pub fn c<'a>(objects: &[Object<'a>], active: &[bool], lazy: &mut HashSet<&'a str>) { for (object, _) in objects.iter().zip(active).filter(|(_, a)| **a) { for global in &object.globals { lazy.remove(global.name); } } }
}

pub mod j6 {
    use std::collections::HashSet;
    pub struct Global<'a> { name: &'a str, module: u32 }
    pub struct Object<'a> { globals: Vec<Global<'a>> }
    pub fn b<'a>(objects: &[Object<'a>], lazy: &mut HashSet<&'a str>) { for object in objects { for global in &object.globals { if global.module == 3 { lazy.remove(global.name); } } if lazy.is_empty() { break; } } }
}

pub mod given {
    pub struct Sym<'a> { pub name: &'a [u8], pub kind: u32 }
    pub struct Obj<'a> { pub syms: Vec<Sym<'a>>, pub rows: Vec<u32> }
    pub fn check(o: &mut Obj<'_>) -> Result<(), u32> { if o.rows.is_empty() { Err(1) } else { Ok(()) } }
    pub fn f<'a>(mut o: Obj<'a>, any: bool) -> Result<Obj<'a>, u32> {
        for s in &mut o.syms { if s.kind == 1 { s.kind = 2; } }
        if any { check(&mut o)?; for &r in o.rows.iter() { if r == 3 { return Err(r); } if r == 4 { return Err(5); } } }
        Ok(o)
    }
}

pub mod r148a {
    use std::collections::HashMap;
    pub struct Object<'o> { names: Vec<&'o [u8]> }
    impl<'o> Object<'o> { pub fn name(&self, i: usize) -> &[u8] { self.names[i] } }
    #[derive(Default)]
    struct Lazy<'a> { map: Option<HashMap<&'a [u8], usize>> }
    fn build<'a>(o: &'a Object<'_>) -> HashMap<&'a [u8], usize> { let mut map = HashMap::new(); map.insert(o.name(0), 0); map }
    fn find<'a>(o: &'a Object<'_>, i: usize, lazy: &mut Lazy<'a>) -> Option<u32> {
        let map = lazy.map.get_or_insert_with(|| build(o));
        map.get(o.name(i)).map(|&at| at as u32)
    }
    fn settle<'a>(o: &'a Object<'_>, i: usize, role: &mut Option<u32>, lazy: &mut Lazy<'a>) -> bool {
        if role.is_none() { if let Some(found) = find(o, i, lazy) { *role = Some(found); } }
        role.is_some()
    }
}

pub mod r148b {
    struct Lazy<'a> { table: Option<&'a [u32]> }
    fn find<'a>(o: &'a [u32], i: usize, lazy: &mut Lazy<'a>) -> Option<u32> {
        let table = match lazy.table { Some(table) => table, None => { lazy.table = Some(o); o } };
        if i < table.len() { Some(table[i]) } else { None }
    }
}

pub mod r144a {
    use std::collections::HashMap;
    pub struct Names<'a> { names: HashMap<&'a [u8], &'a [u8]>, ordered: Vec<(&'a [u8], &'a [u8])> }
    impl<'a> Names<'a> { pub fn redirect(&mut self, stop: impl Fn(&[u8]) -> bool) {
      for (&name, target) in &mut self.names { if stop(target) { *target = name; } }
      for (name, target) in &mut self.ordered { *target = self.names[*name]; } } }
}

pub mod r144d {
    use std::collections::hash_map::{Entry, HashMap};
    pub struct S<'a> { names: HashMap<&'a [u8], &'a [u8]>, order: Vec<&'a [u8]> }
    impl<'a> S<'a> { pub fn insert(&mut self, name: &'a [u8], value: &'a [u8], keep: bool) -> usize { let position;
     match self.names.entry(name) { Entry::Vacant(entry) => { entry.insert(value); position = self.order.len(); self.order.push(value); }
      Entry::Occupied(mut entry) => { if keep { return usize::MAX; } entry.insert(value); position = 0; } } position } }
}

pub mod g118_0 {
    pub struct Chunk { pub discarded: bool }
    pub struct Custom<'a> { pub name: String, pub bytes: &'a [u8], pub chunk: Chunk }
    pub struct Object<'a> { pub custom: Vec<Custom<'a>> }
    pub struct Options { pub keep: bool }
    impl Options { pub fn keep_custom(&self, name: &str) -> bool { self.keep && name.len() > 3 } }
    pub fn rows<'o,'a>(objects: &'o [Object<'a>], active: &[bool], opts: &Options) -> Vec<(usize, &'o Custom<'a>)> {
        let mut rows = Vec::new();
        for (owner, object) in objects.iter().enumerate() { if active[owner] {
            for custom in &object.custom { if !custom.chunk.discarded && opts.keep_custom(&custom.name) { rows.push((owner, custom)); } } } }
        rows
    }
}

pub mod g121_0 {
    #[derive(Clone, Copy)]
    pub enum Recs<'a> { A(&'a [u32]), B(&'a [u64]) }
    #[derive(Clone, Copy)]
    pub struct Rel<'a>(pub Recs<'a>);
    pub struct Chunk<'a> { pub bytes: &'a [u8], pub start: usize }
    pub struct Obj<'a> { pub code: Vec<Chunk<'a>>, pub all: Vec<u32> }
    impl<'a> Obj<'a> { pub fn rel(&self, c: &Chunk<'_>) -> Rel<'_> { Rel(Recs::A(&self.all[c.start..])) } }
    pub fn f(objects: &[Obj<'_>], items: &[usize]) -> usize {
        let mut n = 0;
        for &oi in items { let c = objects[oi].rel(&objects[0].code[0]); let _d = c; n |= 1; }
        n
    }
}

pub mod g122_0 {
    pub struct Common<'a> { pub name: &'a [u8], pub size: u64 }
    pub struct Symbols<'a> { pub commons: Vec<Common<'a>> }
    pub fn f(symbols: &Symbols<'_>, scanned: Vec<Result<Vec<u64>, ()>>) -> Result<Vec<u64>, ()> {
        let mut ranges = Vec::new();
        for object in scanned { ranges.extend(object?); }
        for size in symbols.commons.iter().map(|c| c.size) { ranges.push(size); }
        Ok(ranges)
    }
}

pub mod g139x_pick {
    pub struct Group<'a> {
        pub name: &'a [u8],
        pub entries: Vec<(u8, usize)>,
    }

    /// A borrow of one of two vectors, picked in the inner of two loops, which can `continue` instead.
    pub fn twice(groups: &[Group<'_>], n: usize) -> Result<(), ()> {
        let mut a = vec![false; n];
        let mut b = vec![false; n];
        for group in groups {
            for &(kind, index) in &group.entries {
                let seen = match kind {
                    0 => &mut a[index],
                    _ => &mut b[index],
                };
                if *seen {
                    return Err(());
                }
                *seen = true;
            }
        }
        Ok(())
    }
}

pub mod g180_3 {
    #[derive(Clone, Copy)] pub enum Sym<'l> { Def(&'l [u8]), Undef(&'l [u8]) }
    pub struct Src<'l> { pub m: &'l [u32], pub r: &'l [Sym<'l>] }
    #[derive(Clone, Copy)] pub enum Rows<'l> { Ready(&'l [Sym<'l>]), Deferred(&'l Src<'l>) }
    pub struct O<'l>(pub &'l [u32]);
    pub enum V<'a, 'l> { Object(&'a O<'l>), Summary { name: &'l str, syms: Rows<'l>, lazy: bool } }
    pub trait Input<'l> { fn view(&self) -> V<'_, 'l>; }
    pub fn z5<'l, T: Input<'l>>(f: &T) -> usize {
        let syms = match f.view() { V::Summary { syms, lazy: true, .. } => syms, V::Object(_) | V::Summary { .. } => Rows::Ready(&[]) };
        match syms { Rows::Ready(r) => r.len(), Rows::Deferred(s) => s.m.len() }
    }
}
