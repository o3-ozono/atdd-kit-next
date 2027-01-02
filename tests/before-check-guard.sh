#!/usr/bin/env bash
# AC-118-15 of specs/failures-before/spec.md: check.sh --guard prints the rows
# of the before records of a behavior-preserving change, and the two lines, as
# it does for a spec file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

new_cart guard
old_test
touch works-total
add_guard_test total tests/total.check.sh
commit_all "before the change"
commit="$(git rev-parse HEAD | cut -c 1-7)"
printf 'the change\n' > notes.txt
bash "$record" guard tidy tests/total.check.sh -- 'sh tests/total.check.sh' > /dev/null 2>&1
forget_runs
record_old tidy
assert_eq "AC-118-15: the record: exit code" 0 "$code"
has_line "AC-118-15: the record: the line of the record" "$out" "Recorded before-1"

# The command for all tests fails, and the guard passes.
forget_runs
run_check --guard tidy --all 'sh all.sh'
assert_eq "AC-118-15: the command fails: the state of the guard" "verified" "$(state_of guard-1)"
assert_eq "AC-118-15: the command fails: the state of the row" "failed-before" "$(state_of before-1)"
assert_contains "AC-118-15: the command fails: the row holds the start of the hash" "$(row_of before-1)" "$commit"
assert_contains "AC-118-15: the command fails: the row holds the command" "$(row_of before-1)" "$old"
assert_contains "AC-118-15: the command fails: the line after the row holds the reason" "$(row_after before-1)" "$reason"
assert_eq "AC-118-15: the command fails: the lines that name the rows" 1 "$(lines_from "$out" "Failed before the task:")"
assert_contains "AC-118-15: the command fails: the line names the row" "$(line_with "$out" "Failed before the task:")" "before-1"
assert_eq "AC-118-15: the command fails: the lines that say what is left" 1 "$(lines_from "$out" "Only the command fails:")"
assert_eq "AC-118-15: the command fails: exit code" 1 "$code"
has_line "AC-118-15: the command fails: the result" "$out" "Result: not complete"

# The command for all tests passes.
run_check --guard tidy --all 'true'
assert_eq "AC-118-15: the command passes: the state of the row" "failed-before" "$(state_of before-1)"
no_line "AC-118-15: the command passes" "$out" "Failed before the task:"
no_line "AC-118-15: the command passes" "$out" "Only the command fails:"
assert_eq "AC-118-15: the command passes: exit code" 0 "$code"

# The recorded command passes now.
: > fixed-old
run_check --guard tidy --all 'false'
assert_eq "AC-118-15: the recorded command passes now: the state of the row" "passes-now" "$(state_of before-1)"
no_line "AC-118-15: the recorded command passes now" "$out" "Failed before the task:"
no_line "AC-118-15: the recorded command passes now" "$out" "Only the command fails:"

finish
