#!/usr/bin/env bash
# AC-26 of specs/completion-check/spec.md: when the request names an issue
# number, the atdd skill writes the ID of each AC and BC that it adds in the form
# AC-<issue>-<n> or BC-<issue>-<n>, and leaves the IDs that stand in the spec file
# as they are.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

# The first task is committed with its spec file, whose IDs have no number.
new_sample
cat > discount.py <<'PY'
"""Discounts of a small shop."""


def price_to_pay(total):
    """Return the amount to pay for a total in yen."""
    if total >= 10000:
        return total * 90 // 100
    return total
PY
cat > test_discount.py <<'PY'
import unittest

from discount import price_to_pay


class PriceToPayTest(unittest.TestCase):
    def test_discount_from_the_threshold(self):
        # AC-1
        self.assertEqual(price_to_pay(10000), 9000)

    def test_no_discount_below_the_threshold(self):
        # AC-2
        self.assertEqual(price_to_pay(9999), 9999)


if __name__ == "__main__":
    unittest.main()
PY
mkdir -p specs/discount
cat > specs/discount/spec.md <<'MD'
# discount

## Acceptance criteria

### AC-1
WHEN the total is 10000 yen or more, `price_to_pay` SHALL return the total reduced by 10 percent.

Layer: Unit Test

### AC-2
WHEN the total is below 10000 yen, `price_to_pay` SHALL return the total unchanged.

Layer: Unit Test
MD
commit_sample
run_skill "Issue #12: price_to_pay raises ValueError when the total is negative. Nothing else changes. The spec file is specs/discount/spec.md."

if [ "$live_ran" -eq 1 ]; then
  assert_eq "the new behavior exists" "ValueError" "$(python3 -c '
from discount import price_to_pay
try:
    price_to_pay(-1)
except ValueError:
    print("ValueError")
' 2>&1)"
  headings="$(grep -E '^###[ ]' specs/discount/spec.md | sed -E 's/^###[ ]+//' | awk '{ print $1 }')"
  added="$(printf '%s\n' "$headings" | grep -v -x -e AC-1 -e AC-2)"
  [ -n "$added" ] && pass || fail "AC-26: the spec file has no new AC or BC"
  assert_eq "AC-26: every new ID carries the issue number" "" "$(printf '%s\n' "$added" | grep -E -v '^(AC|BC)-12-[0-9]+$' | paste -sd ' ' -)"
  assert_eq "AC-26: the first new AC" "1" "$(printf '%s\n' "$headings" | grep -c -x 'AC-12-1')"
  # The skill may change the text of an AC that stood, because a negative total
  # no longer falls under it. The ID stays.
  assert_eq "AC-26: the first AC that stood keeps its ID" "1" "$(printf '%s\n' "$headings" | grep -c -x 'AC-1')"
  assert_eq "AC-26: the second AC that stood keeps its ID" "1" "$(printf '%s\n' "$headings" | grep -c -x 'AC-2')"
  rows="$(bash "$check" specs/discount/spec.md --all 'python3 -m unittest -q' 2>&1)"
  assert_eq "AC-26: the state of the new AC" "verified" "$(printf '%s\n' "$rows" | awk '$1 == "AC-12-1" { print $2 }')"
  assert_contains "AC-26: the check is complete" "$rows" "Result: complete"
fi

live_end
