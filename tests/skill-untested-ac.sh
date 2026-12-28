#!/usr/bin/env bash
# AC-11 of specs/completion-check/spec.md: the atdd skill does not leave an AC
# without a test on its own. No user answers in this run, so the spec file
# must hold no line `Not verified:` when the run ends.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(prices):
    return sum(prices)
PY
cat > test_receipt.py <<'PY'
import unittest

from receipt import total


class TotalTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([100, 250]), 350)


if __name__ == "__main__":
    unittest.main()
PY
commit_sample
run_skill "Add receipt(items) to receipt.py. It returns the lines of a receipt: one line for each item with its name and its price, then one line with the total. The receipt must also look good on paper when it is printed."

if [ "$live_ran" -eq 1 ]; then
  lines="$(grep -n 'Not verified:' specs/*/spec.md 2>/dev/null)"
  assert_eq "AC-11: lines 'Not verified:' that the skill wrote without an answer of the user" "" "$lines"
fi

live_end
