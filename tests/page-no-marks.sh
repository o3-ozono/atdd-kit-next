#!/usr/bin/env bash
# AC-37 of spec-page: a spec file in which nothing stood before the task has no mark.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page fresh
reset_records
run_page
assert_eq "AC-37: exit code" "0" "$page_code"
assert_not_contains "AC-37: after reset in a project without a commit" "$(shown)" "This task"

# The same holds when the task never ran reset.
new_page never
run_page
assert_not_contains "AC-37: without reset" "$(shown)" "This task"

# Beside an AC that stood, the new one is marked, so the label exists.
commit_all "first task"
add_ac 3
reset_records
run_page
assert_contains "AC-37: the mark exists beside an AC that stood" "$(shown ac-3)" "This task"

finish
