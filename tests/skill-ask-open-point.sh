#!/usr/bin/env bash
# A regression test of the atdd skill: when the session offers a question tool,
# the skill asks about a point that the request does not decide with that tool,
# and no text of the run holds a question mark.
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
commit_sample
# The user answers each question in the same way, and asks the skill to stop
# there, so that the run ends soon after the question.
answer="Take 10 percent off the sum, rounded down to a whole number, when the sum is 1000 or more. Nothing else changes. Stop after this answer and do no more work. I will ask you to continue later."
offer_question_tool "$answer" "$answer" "$answer" "$answer" "$answer" "$answer"
# The request says neither how large the discount is nor which orders get it.
run_skill "Add a discount for large orders to total(items) in receipt.py."

if [ "$live_ran" -eq 1 ]; then
  [ "$(calls_of_question_tool)" -ge 1 ] && pass || fail "the run holds no call of the question tool"
  assert_contains "the arguments of the calls of the question tool" "$(tr 'A-Z' 'a-z' < "$asked")" "discount"
  assert_eq "the question marks in the texts of the run" "0" "$(marks "$(texts)")"
fi

live_end
