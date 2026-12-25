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
        --crate-name flow --crate-type lib --edition 2024 -C "overflow-checks=${overflow:-yes}" flow.rs
}
frontend flow.ullbc --ullbc
frontend flow.llbc
overflow=no frontend wrap.ullbc --ullbc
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
reject 'Unknown -control-data' -control-function choose=choose -control-data missing "$tmp/flow.ullbc"
reject 'Unknown -control-boolean' -control-function choose=choose -control-boolean missing "$tmp/flow.ullbc"
# Both predicates have the same signature. A literal fragment narrows the
# path, but an ambiguous fragment must never select the first match.
filters='pred=filters::{impl * for *::{closure*}}::call_once'
reject 'Ambiguous' -control-function "$filters" "$tmp/flow.ullbc"
reject 'Ambiguous' -control-function "$filters" -control-source 'pred=*x' "$tmp/flow.ullbc"
reject 'No local ULLBC body' -control-function "$filters" -control-source 'pred=4.' "$tmp/flow.ullbc"
reject 'Unknown -control-source' -control-function x=choose -control-source y=choose "$tmp/flow.ullbc"
reject 'Expected -control-source' -control-function x=choose -control-source x= "$tmp/flow.ullbc"
reject 'Duplicate -control-source' -control-function "$filters" -control-source pred=42 \
    -control-source pred=42 "$tmp/flow.ullbc"
extract -control-function "$filters" -control-source 'pred=*x == 42' -control-data pred "$tmp/flow.ullbc"
grep -Fq 'def data_fn_pred' "$tmp/out/Control_flow.lean"
grep -Fq '.int .u8 (42)' "$tmp/out/Control_flow.lean"
reject 'Expected -control-layout' -control-layout Padded "$tmp/flow.ullbc"
reject 'No local type' -control-layout header=Missing "$tmp/flow.ullbc"
reject 'Ambiguous local type' -control-layout 'header=P*' "$tmp/flow.ullbc"
reject 'Expected a single-target struct' -control-layout h=NotRecord "$tmp/flow.ullbc"
reject 'Duplicate control layout' -control-layout h=Padded -control-layout h=Packed "$tmp/flow.ullbc"
extract -control-layout h=Packed "$tmp/flow.ullbc"
grep -Fq 'def layout_h' "$tmp/out/Control_flow.lean"
grep -Fq '  []' "$tmp/out/Control_flow.lean"
extract -control-function fields=fields -control-data fields "$tmp/wrap.ullbc"
grep -Fq '.binary (.add .wrap)' "$tmp/out/Control_flow.lean"
extract -control-function choose=choose -control-function 'classify=class*' -control-data classify \
    -control-function cycle=cycle -control-function other=other::check \
    -control-function adv=advance -control-data adv \
    -control-function allowed=allowed -control-boolean allowed \
    -control-function configured=configured -control-boolean configured \
    -control-function guarded=with_check -control-boolean guarded \
    -control-function fields=fields -control-data fields \
    -control-layout head=Padded -control-layout payload=Packed \
    -control-function indirect=indirect -control-data indirect "$tmp/flow.ullbc"
# Also run the ordinary functional backend on Charon's compact LLBC.
"$charon" rustc --preset=aeneas --sysroot default --no-code-duplication \
    --dest-file "$tmp/forward.llbc" -- --crate-name forward --crate-type lib --edition 2024 forward.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/forward.llbc"
# Supply an external operation as an instance. It must propagate
# through both calls, including a branch that can return early.
"$charon" rustc --preset=aeneas --sysroot default --opaque crate::query \
    --dest-file "$tmp/calls.llbc" -- --crate-name calls --crate-type lib --edition 2024 calls.rs
if "$aeneas" -backend lean -split-files -lean-external-class 'Lookup],x' \
    -dest "$tmp/out" "$tmp/calls.llbc" >"$tmp/class.log" 2>&1; then
    echo "Expected rejection of malformed class name" >&2
    exit 1
fi
grep -Fq 'expects a dotted identifier' "$tmp/class.log"
mkdir "$tmp/out/Calls"
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar -checks \
    -split-files -lean-external-class calls.Lookup -no-name-hints -dest "$tmp/out/Calls" "$tmp/calls.llbc"
cp Lookup.lean "$tmp/out/Calls/FunsExternal.lean"
cp CallProofs.lean "$tmp/out/"
# Check the evaluated values of named constants with nested constructors.
"$charon" rustc --preset=aeneas --sysroot default --consts values \
    --dest-file "$tmp/evaluated.llbc" -- --crate-name evaluated --crate-type lib --edition 2024 evaluated.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar -checks \
    -dest "$tmp/out" "$tmp/evaluated.llbc"
if grep -Eq 'sorry|^axiom |^opaque |core.mem.size_of' "$tmp/out/Evaluated.lean"; then
    echo "Expected a closed translation of the evaluated layout constants" >&2
    exit 1
fi
# Shared projections in a loop over a promoted slice of byte strings.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/borrowed.llbc" -- \
    --crate-name borrowed --crate-type lib --edition 2024 borrowed.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/borrowed.llbc"
# An outer shared loan may contain a concrete mutable borrow.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/rows.llbc" -- \
    --crate-name rows --crate-type lib --edition 2024 rows.rs
"$aeneas" -backend lean -all-computable -abort-on-error -checks -no-progress-bar \
    -dest "$tmp/out" "$tmp/rows.llbc"
cp RowProofs.lean "$tmp/out/"
# The branches rename a parent. The join must keep the child that names it.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/parent.llbc" -- \
    --crate-name parent --crate-type lib --edition 2024 parent.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -checks -no-progress-bar \
    -dest "$tmp/out" "$tmp/parent.llbc"
cp ParentProofs.lean "$tmp/out/"
# Shared loans around a concrete borrow or a symbolic ADT with borrows can be
# joined. So can `slot`: the mutable borrows in its structure are only read, so
# they become shared ones. Joining `entry` would lose the borrow that its value
# comes from: check the failure before enabling the fallback.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/shared.llbc" -- \
    --crate-name shared --crate-type lib --edition 2024 shared.rs
reject_shared_join() {
    if "$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -checks -no-progress-bar \
        -focus-function "$1" -dest "$tmp/out" "$tmp/shared.llbc" >"$tmp/shared.log" 2>&1; then
        echo "Unexpected shared loan join in $1" >&2
        exit 1
    fi
    grep -Fq "$2" "$tmp/shared.log"
}
reject_shared_join entry 'Cannot destructure a nested concrete borrow'
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -checks -no-progress-bar \
    -focus-function concrete -focus-function symbolic -focus-function slot -dest "$tmp/out" "$tmp/shared.llbc"
"$aeneas" -backend lean -all-computable -abort-on-error -checks -no-progress-bar \
    -dest "$tmp/out" "$tmp/shared.llbc"
cp SharedProofs.lean "$tmp/out/"
# Dependency roots selected by name must survive trait-call simplification,
# even when there is no incoming edge from the local crate.
rustc --crate-name dep --crate-type lib --edition 2024 -Zalways-encode-mir \
    dependency.rs -o "$tmp/libdep.rlib"
echo 'extern crate dep;' > "$tmp/roots.rs"
"$charon" rustc --preset=aeneas --sysroot default --start-from dep::selected \
    --start-from '{impl dep::Flip for dep::Flag}' --include dep --dest-file "$tmp/roots.llbc" -- \
    --crate-name roots --crate-type lib --edition 2024 --extern "dep=$tmp/libdep.rlib" "$tmp/roots.rs"
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/roots.llbc"
# Select a closure with a nested call and a separate named entry point.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/focus.llbc" -- \
    --crate-name focus --crate-type lib --edition 2024 focus.rs
focus() {
    "$aeneas" -backend lean -all-computable -abort-on-error -no-progress-bar \
        -dest "$tmp/out" "$@" "$tmp/focus.llbc"
}
for bad in missing call; do
    if focus -focus-function second -focus-function "$bad" >"$tmp/log" 2>&1; then
        echo "Unexpected success for $bad" >&2
        exit 1
    fi
    grep -Eq '(Ambiguous LLBC function|No LLBC function)' "$tmp/log"
done
focus -focus-function 'parent::{impl * for *::{closure}<*>}::call' -focus-function second
if grep -Eq 'unrelated|^def parent |sorry|^axiom |^opaque ' "$tmp/out/Focus.lean"; then
    echo "Unexpected definition in focused translation" >&2
    exit 1
fi
grep -Fq 'def flip ' "$tmp/out/Focus.lean"
# A mixed-use intrinsic must stay raw. Do not implement a value-returning
# comparison with the elaboration for a zero test.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/mixed.llbc" -- \
    --crate-name mixed --crate-type lib --edition 2024 raw-compare.rs
if "$aeneas" -backend lean -sequential -abort-on-error -dest "$tmp/out" \
    "$tmp/mixed.llbc" >"$tmp/mixed.log" 2>&1; then
    echo "Unexpected translation of mixed raw comparisons" >&2
    exit 1
fi
grep -Fq 'Unsupported operation: &raw const' "$tmp/mixed.log"
# Integer Sum inherits the caller's overflow checks in both the direct
# method and the trait instance passed to Iterator::sum.
for checks in yes no; do
    name=sum_checked
    if [[ $checks = no ]]; then name=sum_wrapping; fi
    "$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/$name.llbc" -- \
        --crate-name "$name" --crate-type lib --edition 2021 -C overflow-checks="$checks" ../src/iterator_sum.rs
    "$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -filter-trait-methods \
        -no-progress-bar -dest "$tmp/out" "$tmp/$name.llbc"
done
if grep -nE '^axiom |^opaque |sorry' "$tmp/out"/Sum{Checked,Wrapping}.lean; then
    echo "Unexpected external declarations in integer sums" >&2
    exit 1
fi
cp SumProofs.lean "$tmp/out/"
cp BorrowedProofs.lean EvaluatedProofs.lean FocusProofs.lean RootProofs.lean ForwardProofs.lean Proofs.lean "$tmp/out/"
# The MIR of a dependency has at most one dereference in a place.
rustc --crate-type rlib --edition 2024 -Zalways-encode-mir -Zmir-opt-level=0 \
    split_places.rs -o "$tmp/libsplit_places.rlib"
"$charon" rustc --preset=aeneas --sysroot default --include 'split_places::_' \
    --dest-file "$tmp/split_places_user.llbc" -- --crate-name split_places_user \
    --crate-type lib --edition 2024 \
    --extern "split_places=$tmp/libsplit_places.rlib" split_places_user.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/split_places_user.llbc"
cp SplitPlacesProofs.lean "$tmp/out/"
# Functions which move the borrows in a table: all of them have to be rejected.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/moved.llbc" -- \
    --crate-name moved_borrows --crate-type lib --edition 2024 moved_borrows.rs
if "$aeneas" -backend lean -strict-joins -no-progress-bar -dest "$tmp/moved" "$tmp/moved.llbc" \
    >"$tmp/log" 2>&1; then
    echo "Expected rejection of moved_borrows.rs" >&2
    exit 1
fi
grep -A1 -F Error "$tmp/log" | sed -nE "s/^Source: '[^']*', lines ([0-9]+):.*/\1/p" >"$tmp/lines"
awk -v errors="$tmp/lines" '
    /^(pub )?fn / { if (name) end[name] = FNR; name = ""; }
    /^pub fn / { name = $0; start[name] = FNR }
    END {
        if (name) end[name] = FNR + 1
        while ((getline line < errors) > 0)
            for (f in start) if (line + 0 >= start[f] && line + 0 < end[f]) found[f] = 1
        for (f in start) if (!(f in found)) { print "Not rejected: " f; bad = 1 }
        exit bad
    }' moved_borrows.rs >&2
# We must not split these iterators: the translation still mentions `Zip`.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/whole_iterators.llbc" -- \
    --crate-name whole_iterators --crate-type lib --edition 2024 whole_iterators.rs
"$aeneas" -backend lean -strict-joins -no-progress-bar -dest "$tmp/whole" "$tmp/whole_iterators.llbc"
for f in effect rest own not_fused; do
    if ! awk -v RS= -v f="${f}_loop.body" '$0 ~ "def " f && /zip\.Zip/ { found = 1 } END { exit !found }' \
        "$tmp/whole/WholeIterators.lean"; then
        echo "The iterator of $f was split" >&2
        exit 1
    fi
done
# These implementations replace the borrows of a structure: we must not adapt
# their methods to the trait. Lean then rejects them.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/replaced_borrows.llbc" -- \
    --crate-name replaced_borrows --crate-type lib --edition 2024 replaced_borrows.rs
"$aeneas" -backend lean -strict-joins -no-progress-bar -dest "$tmp/replaced" \
    "$tmp/replaced_borrows.llbc" >"$tmp/log" 2>&1 || true
if ! grep -q 'Swap.Insts.*Sink Swap' "$tmp/replaced/ReplacedBorrows.lean" ||
    grep -q '>>=' "$tmp/replaced/ReplacedBorrows.lean"; then
    echo "replaced_borrows.rs: an implementation was accepted" >&2
    exit 1
fi
# What is written through a mutable borrow has to arrive: run some functions, and
# compare with the evaluation of their translations below.
"$charon" rustc --preset=aeneas --sysroot default --dest-file "$tmp/written_values.llbc" -- \
    --crate-name written_values --crate-type lib --edition 2024 written_values.rs
"$aeneas" -backend lean -all-computable -abort-on-error -strict-joins -no-progress-bar \
    -dest "$tmp/out" "$tmp/written_values.llbc"
rustc --edition 2024 written_values_run.rs -o "$tmp/written_values_run"
"$tmp/written_values_run" >"$tmp/values.rust"
cp WrittenValuesRun.lean "$tmp/out/"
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
"$lean" -DwarningAsError=true -o Evaluated.olean Evaluated.lean
"$lean" -DwarningAsError=true EvaluatedProofs.lean
"$lean" -DwarningAsError=true -o Roots.olean Roots.lean
"$lean" -DwarningAsError=true RootProofs.lean
"$lean" -DwarningAsError=true -o Focus.olean Focus.lean
"$lean" -DwarningAsError=true FocusProofs.lean
"$lean" -DwarningAsError=true -o Borrowed.olean Borrowed.lean
"$lean" -DwarningAsError=true BorrowedProofs.lean
for file in Calls/{Types,FunsExternal,Funs}; do
    "$lean" -DwarningAsError=true -o "$file.olean" "$file.lean"
done
"$lean" -DwarningAsError=true CallProofs.lean
"$lean" -DwarningAsError=true -o Rows.olean Rows.lean
"$lean" -DwarningAsError=true RowProofs.lean
"$lean" -DwarningAsError=true -o Parent.olean Parent.lean
"$lean" -DwarningAsError=true ParentProofs.lean
"$lean" -DwarningAsError=true -o Shared.olean Shared.lean
"$lean" -DwarningAsError=true SharedProofs.lean
"$lean" -DwarningAsError=true -o SumChecked.olean SumChecked.lean
"$lean" -DwarningAsError=true -o SumWrapping.olean SumWrapping.lean
"$lean" -DwarningAsError=true SumProofs.lean
"$lean" -DwarningAsError=true -o SplitPlacesUser.olean SplitPlacesUser.lean
"$lean" -DwarningAsError=true SplitPlacesProofs.lean
"$lean" -DwarningAsError=true -o WrittenValues.olean WrittenValues.lean
"$lean" -DwarningAsError=true WrittenValuesRun.lean >"$tmp/values.lean"
diff "$tmp/values.rust" "$tmp/values.lean"
