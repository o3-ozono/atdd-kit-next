#!/usr/bin/env bash
# AC-118-8 of specs/failures-before/spec.md: while the project waits for the
# approval and the spec file is open, record.sh before records nothing, does
# not run the command, and prints the IDs that are not approved.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"
. "$root/tests/helpers/approval.sh"

before_cart open
project_waits
forget_runs
record_old
assert_eq "AC-118-8: exit code" 1 "$code"
assert_contains "AC-118-8: the ID that is not approved" "$out" "AC-1"
assert_eq "AC-118-8: the before records" 0 "$(before_records)"
assert_eq "AC-118-8: the runs of the command" 0 "$(old_runs)"

# A call that is not well-formed is refused for its form first.
run_before "$spec" -- "$old"
assert_eq "AC-118-8: a call that is not well-formed: exit code" 2 "$code"

# The open spec file comes before the missing commit.
new_cart open-no-commit
old_test
project_waits
add_ac 1
forget_runs
record_old
assert_eq "AC-118-8: no last commit: exit code" 1 "$code"
assert_contains "AC-118-8: no last commit: the ID that is not approved" "$out" "AC-1"
assert_eq "AC-118-8: no last commit: the runs of the command" 0 "$(old_runs)"

# After the approval, the same call is recorded.
before_cart approved
project_waits
approve
forget_runs
record_old
assert_eq "AC-118-8: after the approval: exit code" 0 "$code"
assert_eq "AC-118-8: after the approval: the before records" 1 "$(before_records)"

finish
