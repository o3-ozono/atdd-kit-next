#!/usr/bin/env bash
# AC-32-1 of specs/completion-check/spec.md: record.sh broken takes the word
# guard in place of an ID, records a run whose command fails for the guards of
# the spec file, and its message names record.sh guard.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_added record
see_guard_broken total tests/total.test.sh
assert_eq "record: exit code" 0 "$broken_code"
assert_contains "record: the message" "$broken_out" "record.sh guard"
assert_eq "record: broken records of the guards" 1 "$(records_of broken guard)"
# The run is no guard, so check.sh shows no row for it.
assert_eq "record: guard records" 0 "$(records_of guard -)"
run_check "$spec" --no-all
assert_eq "record: no guard row" "" "$(state_of guard-1)"

# The run belongs to no AC and no BC, so record.sh looks for no page.
new_added no-page
page_setting "spec_language: en" "spec_page: local"
see_guard_broken total tests/total.test.sh
assert_eq "no page: exit code" 0 "$broken_code"
assert_not_contains "no page: no message about the page" "$broken_out" "page"
assert_eq "no page: broken records of the guards" 1 "$(records_of broken guard)"

finish
