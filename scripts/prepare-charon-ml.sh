#!/usr/bin/env bash
# Keep the pinned Rust extractor and the developer's Charon checkout unchanged.
# Dune follows src/charon to this lightweight copy of the OCaml bindings.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d .charon-ml.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
cp charon/dune-project "$tmp/"
mkdir "$tmp/charon-ml"
cp -R charon/charon-ml/{name_matcher_parser,src} "$tmp/charon-ml/"
patch -s -F 0 -d "$tmp" -p1 < scripts/charon-ml.patch
touch "$tmp/.generated-by-aeneas"
# Avoid invalidating Dune's cache when nothing changed.
if ! diff -qr "$tmp" .charon-ml >/dev/null 2>&1; then
    if [[ -e .charon-ml && ! -f .charon-ml/.generated-by-aeneas ]]; then
        echo "Refusing to overwrite an unmanaged .charon-ml directory" >&2
        exit 1
    fi
    rm -rf .charon-ml
    mv "$tmp" .charon-ml
fi
