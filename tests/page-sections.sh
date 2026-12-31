#!/usr/bin/env bash
# AC-64-17, AC-111-1, AC-111-3, and AC-111-9 of specs/spec-page/spec.md: the page
# shows the four sections of the sheet with their numbers, sources, and
# summaries, and tells the user how to ask about a section.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page sections
write_task <<'JSON'
{
  "why": {"from": "PRD", "summary": ["Nobody sees the total.", "People count by hand."]},
  "how": {"from": "Design Doc", "summary": ["A module adds the prices.", "The screen reads it.", "No other file changes."]},
  "what": {"summary": ["The total is right."]},
  "test": {"summary": ["A command adds two prices.", "A browser shows the sum."]}
}
JSON
run_page
assert_eq "AC-64-17: exit code" "0" "$page_code"
in_order "AC-64-17: the sections in their order" "$(shown)" \
  "1" "Why" "Nobody sees the total." \
  "2" "How it is built" "A module adds the prices." \
  "3" "What must hold" "The total is right." \
  "4" "How it is tested" "A command adds two prices."
n=0
for section in why how what test; do
  n=$((n + 1))
  assert_eq "AC-64-17: one section $section" "1" "$(count_of "$section")"
  assert_eq "AC-64-17: the number of the section $section" "$n" "$(shown "$section-number")"
  assert_eq "AC-64-17: the section $section is open" "no" "$(folded "$section")"
done
assert_eq "AC-64-17: the heading of why" "Why" "$(shown why-heading)"
assert_eq "AC-64-17: the heading of how" "How it is built" "$(shown how-heading)"
assert_eq "AC-64-17: the heading of what" "What must hold" "$(shown what-heading)"
assert_eq "AC-64-17: the heading of test" "How it is tested" "$(shown test-heading)"

in_order "AC-111-1: the summary of why" "$(shown_open why)" "Nobody sees the total." "People count by hand."
in_order "AC-111-1: the summary of how" "$(shown_open how)" "A module adds the prices." "The screen reads it." "No other file changes."
in_order "AC-111-1: the summary of what" "$(shown_open what)" "The total is right."
in_order "AC-111-1: the summary of test" "$(shown_open test)" "A command adds two prices." "A browser shows the sum."

in_order "AC-111-3: the source of why" "$(shown_open why)" "Why" "PRD" "Nobody sees the total."
in_order "AC-111-3: the source of how" "$(shown_open how)" "How it is built" "Design Doc" "A module adds the prices."

in_order "AC-111-9: below the section test" "$(shown_open)" "A browser shows the sum." "$(shown ask)"
assert_contains "AC-111-9: the sentence names the number" "$(shown ask)" "by its number"
assert_eq "AC-111-9: the sentence is open" "no" "$(folded ask)"
assert_not_contains "AC-111-9: the sentence is not in the section test" "$(shown test)" "by its number"

# A page in Japanese has the Japanese labels.
run_page --lang ja
assert_eq "AC-64-17: exit code in Japanese" "0" "$page_code"
in_order "AC-64-17: the Japanese headings" "$(shown)" "なぜ作るか" "どう作るか" "何を満たせば完了か" "どう確かめるか"
assert_contains "AC-111-9: the Japanese sentence" "$(shown ask)" "番号"

# A task without a sheet has no section and no such sentence.
rm "$sheet_file"
run_page
assert_eq "AC-64-17: exit code without a sheet" "0" "$page_code"
for anchor in why how what test ask; do
  assert_eq "AC-64-17: no element $anchor without a sheet" "0" "$(count_of "$anchor")"
done

finish
