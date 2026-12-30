#!/usr/bin/env bash
# AC-15 of specs/spec-page/spec.md: without the setting spec_page, the atdd
# skill asks where the page goes, and saves the answer.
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
printf 'spec_language: en\npbt_library: none\n' > .atdd-kit/config.yml
save_report_flow
commit_sample
live_keep_session=1
# The request leaves nothing to ask: a run that stops with a question writes no test.
run_skill "Add receipt(items) to receipt.py. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  # Nobody answered yet, so the setting is not decided, and one text of the run gives the three choices.
  assert_eq "AC-15: the setting before the answer" "" "$(grep '^spec_page:' "$proj/.atdd-kit/config.yml")"
  asked="$(first_step 'kind == "text" && detail ~ /artifact/ && detail ~ /local/ && detail ~ /none/')"
  [ -n "$asked" ] && pass || fail "AC-15: no text of the run names the choices artifact, local, and none for the page"
  if [ "$fails" -eq 0 ]; then
    answer_skill "local. Save this answer and stop there for now. I will ask you to continue later."
    assert_eq "AC-15: the saved answer" "spec_page: local" "$(grep '^spec_page:' "$proj/.atdd-kit/config.yml")"
  fi
fi

live_end
