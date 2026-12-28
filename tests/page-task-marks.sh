#!/usr/bin/env bash
# AC-2 of spec-page: beside ACs and BCs that stood before, the ones of the task are marked.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# The first task ends with a commit. The second task changes AC-1 and adds AC-3.
# AC-2, AC-4, and BC-1 stay.
second_task() {
  add_ac 4
  commit_all "first task"
  sed 's/step 1 runs/step 1 ends/' "$spec" > spec.new && mv spec.new "$spec"
  add_ac 3
  reset_records
}

new_page marks
second_task
run_page
assert_eq "AC-2: exit code" "0" "$page_code"
assert_contains "AC-2: a changed AC" "$(shown ac-1)" "This task"
assert_contains "AC-2: an added AC" "$(shown ac-3)" "This task"
assert_not_contains "AC-2: an AC that stays" "$(shown ac-4)" "This task"
assert_not_contains "AC-2: an AC without a test that stays" "$(shown ac-2)" "This task"
assert_not_contains "AC-2: a BC that stays" "$(shown bc-1)" "This task"

# A changed term makes the BC one of the task.
sed 's/1 or more/2 or more/' "$spec" > spec.new && mv spec.new "$spec"
run_page
assert_contains "AC-2: a changed BC" "$(shown bc-1)" "This task"

finish
