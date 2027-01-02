#!/usr/bin/env bash
# AC-118-10 of specs/failures-before/spec.md: when no row fails and the
# command of the completion check passes, check.sh answers complete, whatever
# the states of the rows of the before records are.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

before_cart complete
verify_ac 1
record_old

run_check "$spec" --all 'true'
assert_eq "AC-118-10: the command still fails: the state of the row" "failed-before" "$(state_of before-1)"
assert_eq "AC-118-10: the command still fails: exit code" 0 "$code"
has_line "AC-118-10: the command still fails: the result" "$out" "Result: complete"

: > fixed-old
run_check "$spec" --all 'true'
assert_eq "AC-118-10: the command passes now: the state of the row" "passes-now" "$(state_of before-1)"
assert_eq "AC-118-10: the command passes now: exit code" 0 "$code"
has_line "AC-118-10: the command passes now: the result" "$out" "Result: complete"

finish
