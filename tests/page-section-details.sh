#!/usr/bin/env bash
# AC-111-2 of specs/spec-page/spec.md: each part in the details of a section is a
# folded part of its own, with the title of the part as its label.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page details
write_task <<'JSON'
{
  "why": {"details": [
    {"table": "Goal and limits", "columns": ["Item", "Content"], "rows": [["Goal", "See the total"]]},
    {"output": "What a user sees now", "now": "no total"}
  ]},
  "test": {"details": [{"steps": "Order of the tests", "items": ["Add a price"]}]}
}
JSON
run_page
assert_eq "AC-111-2: exit code" "0" "$page_code"

# part <anchor> <title> <content>: the part is folded, the title is its label,
# and the content shows only after the reader opens it.
part() {
  assert_eq "AC-111-2: one part $1" "1" "$(count_of "$1")"
  assert_eq "AC-111-2: $1 is folded" "yes" "$(folded "$1")"
  assert_eq "AC-111-2: the label of $1" "$2" "$(label_of "$1")"
  assert_contains "AC-111-2: the content of $1" "$(shown "$1")" "$3"
  assert_not_contains "AC-111-2: the content of $1 is not open" "$(shown_open)" "$3"
}
part why-part-1 "Goal and limits" "See the total"
part why-part-2 "What a user sees now" "no total"
part test-part-1 "Order of the tests" "Add a price"
in_order "AC-111-2: the parts stand in their section, in the order of the sheet" "$(shown_open why)" "Goal and limits" "What a user sees now"
assert_contains "AC-111-2: the part of test" "$(shown_open test)" "Order of the tests"
for anchor in why-part-3 how-part-1 what-part-1 test-part-2; do
  assert_eq "AC-111-2: no part $anchor" "0" "$(count_of "$anchor")"
done

finish
