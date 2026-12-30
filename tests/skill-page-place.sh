#!/usr/bin/env bash
# AC-31 of specs/spec-page/spec.md: the atdd skill tells the user where the page
# is before it writes the first test.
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
printf 'spec_language: en\nspec_page: local\npbt_library: none\n' > .atdd-kit/config.yml
save_report_flow
commit_sample
# The request leaves nothing to ask: a run that stops with a question writes no test.
run_skill "Add receipt(items) to receipt.py. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  first_test="$(first_step "$writes_test")"
  [ -n "$first_test" ] || fail "no step of the run wrote a test file"
  built="$(first_step 'kind == "Bash" && detail ~ /python3? [^ ]*page[.]py/')"
  [ -n "$built" ] || fail "AC-31: no step of the run built the page"
  # The place is the path of the HTML file in .atdd-kit/page/.
  told="$(awk -F '\t' -v built="${built:-999999}" '$1 > built && $2 == "text" && $4 ~ /\.atdd-kit\/page\/[^ ]*\.html/ { print $1; exit }' "$work/steps")"
  before "AC-31: a text gave the place of the page before the first test was written" "$told" "$first_test"
fi

live_end
