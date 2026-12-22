module
public import Aeneas.Std.Alloc.Vec
public section

namespace Aeneas.Std

/-- An owned path is a buffer of bytes, not necessarily UTF-8, on all platforms.
There are no models of its operations: this allows translating functions over
types which contain paths, without looking at the paths. -/
@[rust_type "std::path::PathBuf" (body := .opaque)]
structure std.path.PathBuf where
  bytes : alloc.vec.Vec U8

end Aeneas.Std
