pub struct Reloc { pub sites: Vec<Vec<u32>> }
pub struct Layout<'a> { pub names: &'a [u32], pub reloc: Reloc }
pub fn f(files: &[u32], layout: &Layout<'_>) -> u32 {
    let mut out = 0;
    for (file, _) in files.iter().enumerate() {
        for x in &layout.reloc.sites[file] { out = *x; }
    }
    out
}
