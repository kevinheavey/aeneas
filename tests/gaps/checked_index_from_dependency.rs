fn each(n: u32, mut emit: impl FnMut(u32)) { for x in 0..n { emit(x); } }
    pub fn a(n: u32) -> [u32; 8] {
        let mut counts = [0u32; 8];
        each(n, |x| counts[(x % 8) as usize] += 1);
        counts
    }
