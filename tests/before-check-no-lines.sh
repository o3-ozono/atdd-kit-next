#!/usr/bin/env bash
# AC-118-14 of specs/failures-before/spec.md: when the command of the
# completion check passed or did not run, or no row has the state
# failed-before, check.sh prints neither the line `Failed before the task:`
# nor the line `Only the command fails:`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# neither <name>: the last output of check.sh holds neither line.
neither() {
  no_line "AC-118-14: $1" "$out" "Failed before the task:"
  no_line "AC-118-14: $1" "$out" "Only the command fails:"
}

before_cart lines
verify_ac 1
record_old

run_check "$spec" --all 'true'
assert_eq "AC-118-14: the command passed: the state of the row" "failed-before" "$(state_of before-1)"
neither "the command passed"

run_check "$spec" --no-all
assert_eq "AC-118-14: the command did not run: the state of the row" "failed-before" "$(state_of before-1)"
neither "the command did not run"

# The recorded command passes now, and the command of the completion check fails.
: > fixed-old
run_check "$spec" --all 'false'
assert_eq "AC-118-14: no row with the state: the state of the row" "passes-now" "$(state_of before-1)"
assert_eq "AC-118-14: no row with the state: exit code" 1 "$code"
neither "no row with the state failed-before"

# The key has no before record, and the command of the completion check fails.
before_cart no-record
verify_ac 1
run_check "$spec" --all 'false'
assert_eq "AC-118-14: no before record: exit code" 1 "$code"
neither "no before record"

finish
