#!/usr/bin/env bash
# AC-36 of spec-page: record.sh reset writes down the assumptions of the last commit.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page assumed
commit_all "first task"
awk '{ print } /^- Prices are in one currency\.$/ { print "- Tax is included." }' "$spec" > spec.new && mv spec.new "$spec"
reset_records
base="$(ls .atdd-kit/run/*.base 2>/dev/null | head -n 1)"
assert_file "AC-36: the list of what stood" "${base:-.atdd-kit/run/none.base}"
assert_eq "AC-36: the assumption of the last commit" "1" "$(grep -c 'Prices are in one currency\.' "$base" 2>/dev/null)"
assert_eq "AC-36: the assumption of the task" "0" "$(grep -c 'Tax is included\.' "$base" 2>/dev/null)"

# The ACs and the BCs are still found in the list.
run_check "$spec" --all 'true'
assert_eq "AC-36: an AC that stood" "earlier" "$(state_of AC-1)"
assert_eq "AC-36: a BC that stood" "earlier" "$(state_of BC-1)"

finish
