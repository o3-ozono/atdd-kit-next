#!/usr/bin/env bash
# AC-2 of specs/completion-check/spec.md: a second task on a spec file is complete
# when the first task was not committed and its records were removed by reset.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Three tasks in a row in a project without Git.
new_cart in-a-row
for n in 1 2 3; do
  add_ac "$n"
  reset_records
  add_test "$n" "tests/$n.test.sh"
  red "$n" "tests/$n.test.sh"
  touch "impl-$n"
done
run_check "$spec" --all 'sh all.sh'
assert_eq "in a row: state of the AC of the first task" "earlier" "$(state_of AC-1)"
assert_eq "in a row: state of the AC of the second task" "earlier" "$(state_of AC-2)"
assert_eq "in a row: state of the AC of the third task" "verified" "$(state_of AC-3)"
assert_contains "in a row: result" "$out" "Result: complete"
assert_eq "in a row: exit code" 0 "$code"

finish
