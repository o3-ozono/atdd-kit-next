#!/usr/bin/env bash
# AC-12, AC-14, AC-16, and AC-64-15 of specs/spec-page/spec.md: before the atdd
# skill writes the first test, it has one reader read the ACs, writes the sheet
# of the task, builds the page of the spec file, and runs the writing check of
# the settings on the text of the page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(items):
    return sum(price for _, price in items)
PY
cat > test_receipt.py <<'PY'
import unittest

from receipt import total


class TotalTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([("tea", 300), ("cake", 450)]), 750)


if __name__ == "__main__":
    unittest.main()
PY
printf 'spec_language: en\nspec_page: local\nwriting_check: bash tools/check-text.sh\npbt_library: none\n' > .atdd-kit/config.yml
save_report_flow
mkdir tools
cat > tools/check-text.sh <<'SH'
#!/bin/sh
# A writing check for the test: it keeps the text that it is given and finds nothing.
if [ "$#" -gt 0 ]; then cat "$@"; else cat; fi >> tools/check-text.log
echo "No finding."
SH
commit_sample
# The request leaves nothing to ask: a run that stops with a question writes no test.
run_skill "Add receipt(items) to receipt.py. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  first_test="$(first_step "$writes_test")"
  [ -n "$first_test" ] || fail "no step of the run wrote a test file"

  # AC-12: the page exists, and page.py ran in a step before the first test.
  page_file="$(ls "$proj"/.atdd-kit/page/*.html 2>/dev/null | head -n 1)"
  assert_file "AC-12: the page" "${page_file:-$proj/.atdd-kit/page/none.html}"
  ran_before_test "AC-12: page.py did not run before the first test was written" 'python3? [^ ]*page[.]py'

  # AC-14: the check got the text file of the page, before any text named the page.
  log="$(cat "$proj/tools/check-text.log" 2>/dev/null)"
  assert_contains "AC-14: the check got the text of the page" "$log" "AC-1"
  assert_not_contains "AC-14: the check got the text file, without markup" "$log" "<div"
  # A command that only reads the script of the check does not run it.
  before "AC-14: the check ran before a text named the page" "$(first_step 'kind == "Bash" && detail ~ /bash [^ ]*check-text[.]sh/')" \
    "$(first_step 'kind == "text" && detail ~ /[.]atdd-kit\/page\/[^ ]*[.]html/')"

  # AC-16: one reader got the ACs before the first test, and no second one.
  reader='kind == "Agent" && detail ~ /SHALL/'
  before "AC-16: a reader got the ACs before the first test was written" "$(first_step "$reader")" "$first_test"
  assert_eq "AC-16: readers that got the ACs" "1" "$(awk -F '\t' '$2 == "Agent" && $4 ~ /SHALL/' "$work/steps" | wc -l | tr -d ' ')"

  # AC-64-15: the sheet exists before the first test with its four sections, and
  # page.py builds the page from it.
  sheet="$(ls "$proj"/.atdd-kit/page/*.sheet.json 2>/dev/null | head -n 1)"
  assert_file "AC-64-15: the sheet" "${sheet:-$proj/.atdd-kit/page/none.sheet.json}"
  before "AC-64-15: the sheet was written before the first test" \
    "$(first_step 'status != "refused" && (kind == "Write" || kind == "Bash") && detail ~ /[.]sheet[.]json/')" "$first_test"
  spec_file="$(cd "$proj" && ls specs/*/spec.md 2>/dev/null | head -n 1)"
  rebuilt="$(cd "$proj" && python3 "$root/plugins/atdd-kit/skills/atdd/scripts/page.py" "${spec_file:-specs/none/spec.md}" 2>&1)"
  assert_contains "AC-64-15: page.py builds the page from the sheet" "$rebuilt" "Page: "
  sections="$(python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    sheet = json.load(f)
print(" ".join(s for s in ("why", "how", "what", "test") if sheet.get(s, {}).get("summary")))
' "${sheet:-/dev/null}" 2>/dev/null)"
  assert_eq "AC-64-15: the sections of the sheet with a summary" "why how what test" "$sections"
fi

live_end
