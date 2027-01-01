#!/usr/bin/env bash
# AC-117-12 of specs/test-commands/spec.md: when check.sh ran the selection
# command and it passed, an AC of an earlier task is shown as `earlier`, and its
# row says that the selected tests pass.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# earlier_cart <name>: AC-1 is in the last commit, and the task adds AC-2, whose
# test was red and passes now.
earlier_cart() {
  new_cart "$1"
  add_ac 1
  counted_commands
  commit_all "before the task"
  add_ac 2
  reset_records
  add_test 2 tests/two.test.sh
  red 2 tests/two.test.sh
  : > impl-2
}

row_of() { printf '%s\n' "$out" | awk -v id="$1" '$1 == id { print; exit }'; }

earlier_cart select
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
run_chosen "$spec"
assert_eq "AC-117-12: exit code" 0 "$code"
assert_eq "AC-117-12: the state of the AC of the earlier task" "earlier" "$(state_of AC-1)"
assert_contains "AC-117-12: the row of the AC of the earlier task" "$(row_of AC-1)" "the selected tests pass"
assert_not_contains "AC-117-12: the row does not say that all tests pass" "$(row_of AC-1)" "all tests pass"
assert_eq "AC-117-12: the state of the AC of the task" "verified" "$(state_of AC-2)"
assert_eq "AC-117-12: the runs of the command of test_command" 0 "$(runs_of every)"
has_line "AC-117-12: the result" "$out" "Result: complete"

# With a selection command that fails, the AC of the earlier task is not shown
# as earlier.
earlier_cart select-fails
set_lines 'test_command: sh every.sh' 'test_select_command: sh select.sh'
echo 1 > select.rc
run_chosen "$spec"
assert_eq "AC-117-12: the selection command fails: exit code" 1 "$code"
assert_eq "AC-117-12: the selection command fails: the state of the AC of the earlier task" "FAIL" "$(state_of AC-1)"

finish
