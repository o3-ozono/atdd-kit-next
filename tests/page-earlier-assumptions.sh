#!/usr/bin/env bash
# AC-35 of spec-page: the assumptions of the task come first, the earlier ones are folded.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# add_assumption <sentence>: add an assumption after the first one.
add_assumption() {
  awk -v line="- $1" '{ print } /^- Prices are in one currency\.$/ { print line }' "$spec" > spec.new && mv spec.new "$spec"
}

new_page folded
reset_records
run_page
assert_eq "AC-35: no folded part when no assumption stood" "0" "$(python3 "$page_text" count "$html_file" earlier-assumptions 2>&1)"

commit_all "first task"
add_assumption "Tax is included."
reset_records
run_page
assert_eq "AC-35: exit code" "0" "$page_code"
assert_eq "AC-35: one folded part" "1" "$(python3 "$page_text" count "$html_file" earlier-assumptions 2>&1)"
assert_contains "AC-35: the earlier assumption is folded" "$(shown earlier-assumptions)" "Prices are in one currency."
assert_not_contains "AC-35: the new assumption is not folded" "$(shown earlier-assumptions)" "Tax is included."
in_order "AC-35: the new assumption comes first" "$(shown assumptions)" "Tax is included." "Prices are in one currency."
if grep -q '<details id="earlier-assumptions">' "$html_file"; then pass; else fail "AC-35: the folded part is not closed"; fi

finish
