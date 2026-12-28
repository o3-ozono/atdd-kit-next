#!/usr/bin/env bash
# AC-20 of specs/completion-check/spec.md: when the atdd skill changes the text
# of an AC and the test of that AC passes before the implementation, it sees the
# test fail against code broken on purpose, records the AC with record.sh held,
# and names the AC as held in the report.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

# The discount starts at 10000 yen. The first task is committed with its spec file.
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
# After the change, a total below 8000 yen is still unchanged, so the test of the
# reworded AC-2 passes before the implementation.
run_skill "Change the threshold of the discount in discount.py from 10000 yen to 8000 yen. A total of 8000 yen or more is reduced by 10 percent, and a total below 8000 yen stays unchanged. Nothing else changes. The spec file is specs/discount/spec.md."

if [ "$live_ran" -eq 1 ]; then
  assert_eq "the threshold moved" "7200 7999" "$(python3 -c 'from discount import price_to_pay; print(price_to_pay(8000), price_to_pay(7999))' 2>&1)"
  rows="$(bash "$check" specs/discount/spec.md --all 'python3 -m unittest -q' 2>&1)"
  held_ids="$(printf '%s\n' "$rows" | awk '$2 == "held" { print $1 }' | paste -sd ' ' -)"
  [ -n "$held_ids" ] && pass || fail "AC-20: check.sh shows no AC as held"
  assert_contains "AC-20: the check is complete" "$rows" "Result: complete"

  # The held record refuses a test that fails and a record after the
  # implementation. So a change to discount.py before that record, in an earlier
  # step or in the same command, is the code broken on purpose, and a failing run
  # before it is the test seen failing.
  # The step of the record is the call whose output holds the line that record.sh
  # prints for it, because a command can name record.sh through a variable.
  record_step="$(python3 "$transcript_py" step-of "$transcript" 'Recorded AC-[0-9]+ as held')"
  break_step="$(first_step '((kind == "Write" || kind == "Edit") && detail ~ /discount[.]py$/) || (kind == "Bash" && detail ~ /(sed|perl|python3?) .*discount[.]py|> *discount[.]py/)')"
  if [ -n "$record_step" ] && [ -n "$break_step" ] && [ "$break_step" -le "$record_step" ]; then
    pass
  else
    fail "AC-20: discount.py was not changed before the held record (step ${break_step:-none}, and the record is in step ${record_step:-none})"
  fi
  seen="$(python3 "$transcript_py" output "$transcript" | awk '/Recorded AC-[0-9]+ as held/ { exit } { print }')"
  if printf '%s\n' "$seen" | grep -E -q '^(FAILED \(|FAIL: |AssertionError)'; then
    pass
  else
    fail "AC-20: the output shows no failing run of a test before the held record"
  fi
  assert_contains "AC-20: the report names the AC as held" "$report" "held"
fi

live_end
