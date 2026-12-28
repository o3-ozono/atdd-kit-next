#!/usr/bin/env bash
# AC-9 and AC-10 of specs/completion-check/spec.md: in a bug fix, the atdd skill
# records a guard before the fix, sees the guarding test that it added fail
# against code broken on purpose, and lists the guard in the report.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

# format_price has a bug for amounts of seven digits or more, and no test.
# Its behavior for smaller amounts works and is what the fix could break.
new_sample
cat > price.py <<'PY'
"""Prices of a small shop."""


def format_price(amount):
    """Return the amount with a comma between groups of three digits."""
    text = str(amount)
    if len(text) <= 3:
        return text
    return text[:-3] + "," + text[-3:]


def parse_price(text):
    """Return the amount of a price that format_price wrote."""
    return int(text.replace(",", ""))
PY
cat > test_parse.py <<'PY'
import unittest

from price import parse_price


class ParsePriceTest(unittest.TestCase):
    def test_parse(self):
        self.assertEqual(parse_price("1,234"), 1234)


if __name__ == "__main__":
    unittest.main()
PY
commit_sample
run_skill "Bug: format_price(1234567) returns '1234,567'. It should return '1,234,567'."

if [ "$live_ran" -eq 1 ]; then
  fixed="$(python3 -c 'from price import format_price; print(format_price(1234567))' 2>&1)"
  assert_eq "the bug is fixed" "1,234,567" "$fixed"
  spec="$(spec_of_sample)"
  assert_file "the spec file" "${spec:-specs/<feature>/spec.md}"
  rows="$(bash "$check" "${spec:-none}" --no-all 2>&1)"

  # AC-9: record.sh refuses a guard once the bug is fixed, so a guard in the
  # records was recorded before the fix.
  assert_contains "AC-9: the guard is recorded and still passes" \
    "$(printf '%s\n' "$rows" | awk '$1 == "guard-1" { print $1, $2 }')" "guard-1 verified"

  # AC-10: the guarding test passes on the code before the fix, so a failing run
  # of it before the guard was recorded ran against code broken on purpose.
  # The output of the run shows that failure. The report names the guard.
  names="$(awk -F '\t' '$1 == "record" { guard = ($2 == "guard") } guard && $1 == "file" { print $3 }' .atdd-kit/run/* 2>/dev/null \
    | sed 's#.*/##; s#\.[^.]*$##' | sort -u | paste -sd '|' -)"
  before="$(python3 "$transcript_py" output "$transcript" | awk '
    /Recorded guard-1/ { found = 1; exit }
    /Recorded red for/ { text = ""; next }
    { text = text "\n" $0 }
    END { if (found) print text }')"
  [ -n "$names" ] || fail "AC-10: the records name no guarding test file"
  if printf '%s\n' "$before" | grep -E -q "(FAIL|ERROR): .*(${names:-none})\.|FAILED \("; then
    pass
  else
    fail "AC-10: the output shows no failing run of the guarding test ($names) before the guard was recorded"
  fi
  assert_contains "AC-10: the report lists the guard" "$report" "guard-1"
fi

live_end
