pub fn length(o: Option<u32>, start: u32, mut lines: u32) -> (u32, u32) {
      let end = o.map_or(0, |n| {
          lines += 1;
          start + n
      });
      (end, lines)
  }
