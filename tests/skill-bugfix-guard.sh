#!/usr/bin/env bash
# AC-9 and AC-10 of specs/completion-check/spec.md: in a bug fix, the atdd skill
# records a guard before the fix. For the guarding test that it added, it breaks
# the code on purpose, records the failing run with record.sh broken, restores
# the code, records the guard, and lists the guard in the report.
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

  # AC-10: record.sh broken records only a run that fails. record.sh guard
  # records a guard with a test file that is not in the last commit only after
  # such a run with the same command and the same test files, and only when the
  # tests pass. So a broken record for the guards before a guard record shows
  # that the skill saw the added test fail against broken code and restored
  # the code. check.sh names that run in the row of the guard.
  kinds="$(cat .atdd-kit/run/*.records 2>/dev/null | awk -F '\t' '$1 == "record" && (($2 == "broken" && $3 == "guard") || $2 == "guard") { printf "%s ", $2 }')"
  case "$kinds" in
    "broken "*"guard "*) pass ;;
    *) fail "AC-10: no broken record for the guards before the guard record (records: ${kinds:-none})" ;;
  esac
  if printf '%s\n' "$rows" | grep -E '^guard-[0-9]+ +verified ' | grep -q 'failed against broken code'; then
    pass
  else
    fail "AC-10: no row of a guard says that its tests failed against broken code"
  fi
  assert_contains "AC-10: the report lists the guard" "$report" "guard-1"
fi

live_end
