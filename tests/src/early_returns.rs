//@ [!lean] skip
//@ charon-args=--no-code-duplication
//@ [lean] aeneas-args=-strict-joins -filter-trait-methods
//! Return values and variables that only some paths assign, with labels and nested loops.
//! `tests/random_borrows.py` doesn't cover these.

pub mod r139_scan {
    pub struct Reader<'a> {
        pub bytes: &'a [u8],
        pub pos: usize,
    }

    impl<'a> Reader<'a> {
        pub fn byte(&mut self) -> Result<u8, ()> {
            let &b = self.bytes.get(self.pos).ok_or(())?;
            self.pos += 1;
            Ok(b)
        }
        pub fn name(&mut self) -> Result<&'a [u8], ()> {
            let n = self.byte()? as usize;
            let s = self.bytes.get(self.pos..).ok_or(())?.get(..n).ok_or(())?;
            self.pos += n;
            Ok(s)
        }
    }

    pub fn symbols<'a>(bytes: &'a [u8]) -> Result<Vec<&'a [u8]>, ()> {
        let mut found = Vec::new();
        let mut reader = Reader { bytes, pos: 0 };
        while reader.pos < reader.bytes.len() {
            let id = reader.byte()?;
            let mut sub = Reader { bytes: reader.name()?, pos: 0 };
            if id != 8 {
                continue;
            }
            for _ in 0..sub.byte()? {
                if matches!(sub.bytes[sub.pos..], [0, flags, ..] if flags & 0x90 == 0 && flags & 3 != 2) {
                    sub.pos += 2;
                    sub.byte()?;
                    found.push(sub.name()?);
                    continue;
                }
                let kind = sub.byte()?;
                let flags = sub.byte()?;
                let undefined = flags & 0x10 != 0;
                let name = match kind {
                    0 | 2 | 4 | 5 => {
                        sub.byte()?;
                        if !undefined || flags & 0x40 != 0 { Some(sub.name()?) } else { None }
                    }
                    1 => {
                        let name = sub.name()?;
                        if !undefined {
                            if flags & 3 != 3 {
                                sub.byte()?;
                                sub.byte()?;
                            }
                            sub.byte()?;
                            if flags & 3 == 3 {
                                sub.byte()?;
                            }
                        }
                        Some(name)
                    }
                    3 => {
                        sub.byte()?;
                        None
                    }
                    _ => return Err(()),
                };
                if !undefined && flags & 3 != 2 && kind != 3 {
                    found.push(name.ok_or(())?);
                }
            }
        }
        Ok(found)
    }
}

pub mod g161_0 {
    fn pick(n: usize) -> Result<Option<String>, ()> {
        if n == 7 { Err(()) } else { Ok((n > 3).then(String::new)) }
    }
    pub fn f3(lists: &[Vec<usize>], k: &mut (usize, usize), first: bool) -> Result<Option<String>, ()> {
        let mut found: Option<String> = None;
        'all: while let Some(list) = lists.get(k.0) {
            while let Some(&n) = list.get(k.1) {
                k.1 += 1;
                if let Some(it) = pick(n)? {
                    found = Some(it);
                    break 'all;
                }
            }
            *k = (k.0 + 1, 0);
        }
        if first {
            while let Some(list) = lists.get(k.0) {
                k.0 += 1;
                if !list.is_empty() { return Ok(None); }
            }
        }
        if found.is_some() { return Ok(found); }
        Ok(None)
    }
}

pub mod r139_doubles {
    /// Each optional part doubles all that comes after it.
    pub fn read(parts: &[Option<u8>; 8]) -> Result<u32, ()> {
        let mut sum = 0u32;
        if let Some(x) = parts[0] { sum = sum.checked_add(x as u32).ok_or(())?; }
        if let Some(x) = parts[1] { sum = sum.checked_add(x as u32).ok_or(())?; }
        if let Some(x) = parts[2] { sum = sum.checked_add(x as u32).ok_or(())?; }
        if let Some(x) = parts[3] { sum = sum.checked_add(x as u32).ok_or(())?; }
        if let Some(x) = parts[4] { sum = sum.checked_add(x as u32).ok_or(())?; }
        if let Some(x) = parts[5] { sum = sum.checked_add(x as u32).ok_or(())?; }
        Ok(sum)
    }
}

pub mod g185_0 {
    pub fn run<'l>(xs: &'l [u8], n: usize) -> Option<Vec<&'l [u8]>> {
        let mut names: Vec<&'l [u8]> = Vec::new();
        let mut warn: Vec<&'l [u8]> = Vec::new();
        let mut i = 0;
        while i < n { i += 1; if i == 7 { return None; } names.push(xs); warn.push(xs); }
        Some(names)
    }
}
