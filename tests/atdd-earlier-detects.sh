#!/usr/bin/env bash
# The rules for earlier tasks and shared test files must not hide an AC that
# skipped red, or a recorded test that was rewritten.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# A project whose first task is committed, with AC-1 implemented.
second_task() {
  new_cart "$1"
  add_ac 1
  add_test 1 tests/one.test.sh
  touch impl-1
  commit_all "first task"
}

# A new AC that was implemented without red fails.
second_task skipped
add_ac 2
reset_records
add_test 2 tests/two.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "skipped red: state of the new AC" "FAIL" "$(state_of AC-2)"
assert_eq "skipped red: state of the earlier AC" "earlier" "$(state_of AC-1)"
assert_eq "skipped red: exit code" 1 "$code"

# A reset after the implementation does not turn the new AC into an earlier one.
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "late reset: state of the new AC" "FAIL" "$(state_of AC-2)"

# A commit during the task does not turn it into an earlier one either.
commit_all "second task without red"
run_check "$spec" --all 'sh all.sh'
assert_eq "commit during the task: state of the new AC" "FAIL" "$(state_of AC-2)"

# Without reset, the first red record of a task marks where the task started.
second_task no-reset
add_ac 2
add_ac 3
add_test 2 tests/two.test.sh
touch impl-2
add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch impl-3
run_check "$spec" --all 'sh all.sh'
assert_eq "no reset: state of the earlier AC" "earlier" "$(state_of AC-1)"
assert_eq "no reset: state of the AC that skipped red" "FAIL" "$(state_of AC-2)"
assert_eq "no reset: state of the AC with red" "verified" "$(state_of AC-3)"

# An earlier AC whose text changed needs red again.
second_task reworded
sed 's/SHALL show 1/SHALL show 1 with tax/' "$spec" > spec.new && mv spec.new "$spec"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "reworded: state" "FAIL" "$(state_of AC-1)"
assert_contains "reworded: the detail says why" "$out" "text changed"

# A change to the layer line is not a change to the AC.
second_task layer
sed 's/^Layer: unit/Layer: interface (CLI)/' "$spec" > spec.new && mv spec.new "$spec"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "layer: state" "earlier" "$(state_of AC-1)"

# An earlier AC counts only when the command for all tests ran and passed.
second_task broken
reset_records
rm impl-1
run_check "$spec" --all 'sh all.sh'
assert_eq "broken: state when all tests fail" "FAIL" "$(state_of AC-1)"
assert_eq "broken: exit code" 1 "$code"
touch impl-1
run_check "$spec" --no-all
assert_eq "broken: state with --no-all" "FAIL" "$(state_of AC-1)"

# An earlier AC that no test verified does not become earlier when its reason is removed.
second_task reason
printf '\nNot verified: No test can decide it.\nSteps: Look at it.\n' >> "$spec"
commit_all "reason"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "reason: state" "not-verified" "$(state_of AC-1)"
grep -v -e '^Not verified:' -e '^Steps:' "$spec" > spec.new && mv spec.new "$spec"
run_check "$spec" --all 'sh all.sh'
assert_eq "reason: state after the reason is removed" "FAIL" "$(state_of AC-1)"

# A BC of an earlier task is shown as earlier.
second_task bc
printf '\n## Behavior contracts\n\n### BC-1 add an item\n- Postcondition: the total is the sum.\n' >> "$spec"
commit_all "bc"
printf '\n### BC-2 remove an item\n- Postcondition: the item is gone.\n' >> "$spec"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "bc: state of the earlier BC" "earlier" "$(state_of BC-1)"
assert_eq "bc: state of the new BC" "no-record" "$(state_of BC-2)"

# Two ACs share a test file. AC-1 is implemented before the test of AC-2 is written.
shared() {
  new_cart "$1"
  add_ac 1
  add_ac 2
  add_test 1 tests/cart.test.sh
  red 1 tests/cart.test.sh
  touch impl-1
}

# A recorded line that changes while another test is added fails.
shared rewritten
printf '# AC-1 shows 1\ntrue\n' > tests/cart.test.sh
add_test 2 tests/cart.test.sh
red 2 tests/cart.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "rewritten: state of the rewritten test" "FAIL" "$(state_of AC-1)"
assert_eq "rewritten: state of the added test" "verified" "$(state_of AC-2)"

# Lines that are added after the last record fail.
shared added-later
add_test 2 tests/cart.test.sh
red 2 tests/cart.test.sh
touch impl-2
printf 'exit 0\n' >> tests/cart.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "added later: state of the first AC" "FAIL" "$(state_of AC-1)"
assert_eq "added later: state of the second AC" "FAIL" "$(state_of AC-2)"

# The detail says that lines were added.
shared added
add_test 2 tests/cart.test.sh
red 2 tests/cart.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_contains "added: the detail names the file" "$(printf '%s\n' "$out" | grep '^AC-1 ')" "lines were added to tests/cart.test.sh"
assert_not_contains "added: the last AC is not marked" "$(printf '%s\n' "$out" | grep '^AC-2 ')" "lines were added"

# A recorded file without a newline at its end can grow too.
new_cart no-newline
add_ac 1
add_ac 2
printf '# AC-1 shows 1\n[ -f impl-1 ] || exit 1' > tests/cart.test.sh
red 1 tests/cart.test.sh
touch impl-1
printf '\n' >> tests/cart.test.sh
add_test 2 tests/cart.test.sh
red 2 tests/cart.test.sh
touch impl-2
run_check "$spec" --all 'sh all.sh'
assert_eq "no newline: state of the first AC" "verified" "$(state_of AC-1)"

finish
