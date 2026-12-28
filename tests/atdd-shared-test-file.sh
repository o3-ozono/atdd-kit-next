#!/usr/bin/env bash
# AC-3 of specs/completion-check/spec.md: ACs that share one test file can be
# implemented one by one.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart one-by-one
for n in 1 2 3; do add_ac "$n"; done
reset_records
for n in 1 2 3; do
  add_test "$n" tests/cart.test.sh
  red "$n" tests/cart.test.sh
  touch "impl-$n"
done
run_check "$spec" --all 'sh all.sh'
assert_eq "one by one: state of the AC that was recorded first" "verified" "$(state_of AC-1)"
assert_eq "one by one: state of the AC that was recorded second" "verified" "$(state_of AC-2)"
assert_eq "one by one: state of the AC that was recorded last" "verified" "$(state_of AC-3)"
assert_contains "one by one: result" "$out" "Result: complete"
assert_eq "one by one: exit code" 0 "$code"

finish
