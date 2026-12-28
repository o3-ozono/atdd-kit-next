#!/usr/bin/env bash
# AC-38 of spec-page: a record of red or of a guard does not change the page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# page_now: the text of the page without the time of the build.
page_now() { shown | sed 's/Built at [0-9: -]*\.//'; }

new_page same
add_ac 4
commit_all "first task"
add_ac 3
reset_records
run_page
before="$(page_now)"
assert_contains "AC-38: the page before the records" "$before" "AC-3"

add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch works-total
add_guard_test total tests/total.test.sh
see_guard_broken total tests/total.test.sh
guard tests/total.test.sh
touch impl-3
assert_eq "AC-38: the guard is recorded" "0" "$guard_code"
run_check "$spec" --all 'sh all.sh'
assert_eq "AC-38: the test of AC-3 is recorded and passes" "verified" "$(state_of AC-3)"
run_page
assert_eq "AC-38: exit code" "0" "$page_code"
assert_eq "AC-38: the page after the records" "$before" "$(page_now)"

finish
