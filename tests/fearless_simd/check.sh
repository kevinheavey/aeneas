#!/usr/bin/env bash
# Run after building Aeneas and its Lean backend, using Charon's Rust toolchain.
set -euo pipefail
cd "$(dirname "$0")"
root=$(cd ../.. && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
aeneas=${AENEAS_EXE:-$root/bin/aeneas}
charon=${CHARON_EXE:-charon}
crate=fearless_simd-1.3.0
archive=${FEARLESS_SIMD_ARCHIVE:-$tmp/$crate.crate}
if [[ ! -f "$archive" ]]; then
    curl -fsSL "https://static.crates.io/crates/fearless_simd/$crate.crate" -o "$archive"
fi
echo "6a7107516a8be9a4ffe92495f3dbfe04348be0ad18f17c67a1d846511f99e599  $archive" | sha256sum -c -
tar xzf "$archive" -C "$tmp"
rustc --crate-type rlib --crate-name fearless_simd --edition 2024 --cfg 'feature="std"' \
    "$tmp/$crate/src/lib.rs" -o "$tmp/libfearless_simd.rlib"
rustc -O --edition 2024 --extern "fearless_simd=$tmp/libfearless_simd.rlib" native.rs -o "$tmp/native"
"$tmp/native"
for name in kernels unsupported; do
    "$charon" rustc --preset=aeneas --dest-file "$tmp/$name.llbc" -- \
        --crate-name "$name" --crate-type lib --edition 2024 \
        --extern "fearless_simd=$tmp/libfearless_simd.rlib" "$name.rs"
done
extract() {
    "$aeneas" -backend lean -checks -no-progress-bar -sequential -all-computable \
        -dest "$tmp" "$tmp/$1.llbc"
}
if extract unsupported >"$tmp/unsupported.log" 2>&1; then
    echo "unexpected success for unmodeled simd_ne" >&2
    exit 1
fi
grep -F 'Unsupported fearless_simd simd_ne' "$tmp/unsupported.log"
grep -F 'unsupported.rs' "$tmp/unsupported.log"
extract kernels
if grep -E '^(axiom |opaque )|\bsorry\b' "$tmp/Kernels.lean"; then exit 1; fi
cat "$tmp/Kernels.lean" Proofs.lean >"$tmp/Check.lean"
cd "$root/backends/lean"
lake env lean "$tmp/Check.lean" | tee "$tmp/proofs.log"
if grep -F 'sorryAx' "$tmp/proofs.log"; then exit 1; fi
