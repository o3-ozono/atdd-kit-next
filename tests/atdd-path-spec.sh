#!/usr/bin/env bash
# AC-50-1 of specs/completion-check/spec.md: record.sh and check.sh read and
# write the records of a spec file that is given as an absolute path in the
# record file of its path relative to the current folder.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/paths.sh"

new_cart project
add_ac 1
add_test 1 tests/one.test.sh
through_link
reset_records

# A spec file inside the current folder, by a path that does not start with $PWD.
bash "$record" red "$real/$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
assert_eq "inside, red: exit code" 0 "$?"
assert_eq "inside, red: record files" "specs__cart__spec.md.records" "$(record_files)"
assert_eq "inside, red: records" 1 "$(records_of red AC-1)"
touch impl-1
run_check "$spec" --no-all
relative_out="$out"
relative_code="$code"
run_check "$real/$spec" --no-all
assert_eq "inside, check.sh: output" "$relative_out" "$out"
assert_eq "inside, check.sh: exit code" "$relative_code" "$code"
assert_eq "inside, check.sh: state of AC-1" "verified" "$(state_of AC-1)"
reset_out="$(bash "$record" reset "$real/$spec" 2>&1)"
assert_contains "inside, reset: the message" "$reset_out" "Removed the records of specs/cart/spec.md."
assert_eq "inside, reset: records" 0 "$(records_of red AC-1)"

# A spec file outside the current folder.
rm -f impl-1 .atdd-kit/run/*.records
mkdir -p "$outside/specs/cart"
cp "$spec" "$outside/specs/cart/spec.md"
bash "$record" red "$outside/specs/cart/spec.md" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
assert_eq "outside, red: exit code" 0 "$?"
touch impl-1
run_check "$outside_rel/specs/cart/spec.md" --no-all
relative_out="$out"
run_check "$outside/specs/cart/spec.md" --no-all
assert_eq "outside, check.sh: output" "$relative_out" "$out"
assert_eq "outside, check.sh: state of AC-1" "verified" "$(state_of AC-1)"
assert_contains "outside, check.sh: the spec file" "$out" "Spec file: $outside_rel/specs/cart/spec.md"

finish
