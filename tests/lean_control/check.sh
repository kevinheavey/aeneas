#!/usr/bin/env bash
# Uses the pinned Charon toolchain and the built Lean library.
set -euo pipefail
cd "$(dirname "$0")"
root=$(cd ../.. && pwd)
tmp=$(mktemp -d)
trap 'rm -r -- "$tmp"' EXIT
aeneas=${AENEAS_EXE:-$root/bin/aeneas}
charon=${CHARON_EXE:-charon}

frontend() {
    local name=$1
    shift
    "$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/$name" "$@" -- \
        --crate-name flow --crate-type lib --edition 2024 flow.rs
}
frontend flow.ullbc --ullbc
frontend flow.llbc
extract() {
    "$aeneas" -backend lean -lean-control -dest "$tmp/out" "$@"
}
reject() {
    local diagnostic=$1
    shift
    if extract "$@" >"$tmp/log" 2>&1; then
        echo "Expected rejection of $*" >&2
        exit 1
    fi
    grep -F "$diagnostic" "$tmp/log"
}
reject 'Use Charon --ullbc' "$tmp/flow.llbc"
reject 'Ambiguous' -control-function check "$tmp/flow.ullbc"
reject 'No local ULLBC body' -control-function missing "$tmp/flow.ullbc"
reject 'Duplicate' -control-function x=choose -control-function x=cycle "$tmp/flow.ullbc"
reject 'Invalid control projection alias' -control-function 'bad:=cycle' "$tmp/flow.ullbc"
extract -control-function choose=choose -control-function 'classify=class*' \
    -control-function cycle=cycle -control-function other=other::check "$tmp/flow.ullbc"
# Also run the ordinary functional backend on Charon's compact LLBC.
"$charon" rustc --preset=aeneas --sysroot default --no-code-duplication \
    --dest-file "$tmp/forward.llbc" -- --crate-name forward --crate-type lib --edition 2024 forward.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/forward.llbc"
cp ForwardProofs.lean Proofs.lean "$tmp/out/"
cd "$root/backends/lean"
unset LEAN_PATH
libs=$(lake env printenv LEAN_PATH)
lean="$(lean --print-prefix)/bin/lean"
cd "$tmp/out"
export LEAN_PATH="$PWD:$libs"
"$lean" -DwarningAsError=true -o Control_flow.olean Control_flow.lean
"$lean" -DwarningAsError=true Proofs.lean
"$lean" -DwarningAsError=true -o Forward.olean Forward.lean
"$lean" -DwarningAsError=true ForwardProofs.lean
