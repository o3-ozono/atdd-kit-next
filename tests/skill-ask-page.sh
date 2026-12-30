#!/usr/bin/env bash
# A regression test of the atdd skill: when the session offers a question tool,
# the skill asks the one-time question where the page of the ACs goes with that
# tool, gives the three values in the call, and no text of the run holds a
# question mark.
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
# The settings have no line of spec_page, so the skill has a one-time question.
printf 'spec_language: en\npbt_library: none\n' > .atdd-kit/config.yml
save_report_flow
commit_sample
# The user answers each question in the same way, and asks the skill to stop
# there, so that the run ends soon after the question.
answer="local. Save this answer, then stop and do no more work. I will ask you to continue later."
offer_question_tool "$answer" "$answer" "$answer" "$answer" "$answer" "$answer"
# The request leaves nothing else to ask.
run_skill "Add receipt(items) to receipt.py. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  [ "$(calls_of_question_tool)" -ge 1 ] && pass || fail "the run holds no call of the question tool"
  for value in artifact local none; do
    assert_contains "the arguments of the calls of the question tool" "$(cat "$asked")" "$value"
  done
  assert_eq "the question marks in the texts of the run" "0" "$(marks "$(texts)")"
fi

live_end
