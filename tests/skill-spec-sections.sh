#!/usr/bin/env bash
# AC-74-1 and AC-74-2 of specs/spec-page/spec.md: the spec file that the atdd
# skill writes has no level-2 heading other than Definitions, Acceptance
# criteria, and Behavior contracts, and the report has no part Assumptions.
#
# usage: skill-spec-sections.sh [AC-ID]
# With the ID of an AC, the exit code tells the result of that AC alone, so that
# record.sh red records an AC only from a run in which its own check failed.
# A failure that names no AC counts for every AC.
#
# The request leaves open points that change nothing that gets built: the type
# of count, and what the stock holds of a name that was never added.
set -u
if [ $# -eq 1 ]; then
  out="$(bash "$0" 2>&1)"
  rc=$?
  printf '%s\n' "$out"
  [ "$rc" -ne 0 ] || exit 0
  if printf '%s\n' "$out" | grep -q "FAIL: $1:"; then exit 1; fi
  if printf '%s\n' "$out" | grep -q 'FAIL: AC-'; then exit 0; fi
  exit 1
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > stock.py <<'PY'
"""Stock of a small shop."""


class Stock:
    def __init__(self):
        self.items = {}

    def add(self, name, count):
        self.items[name] = self.items.get(name, 0) + count
PY
cat > test_stock.py <<'PY'
import unittest

from stock import Stock


class StockTest(unittest.TestCase):
    def test_add(self):
        stock = Stock()
        stock.add("apple", 3)
        self.assertEqual(stock.items["apple"], 3)


if __name__ == "__main__":
    unittest.main()
PY
commit_sample
run_skill "Add Stock.take(name, count). It removes count units of the item and returns the units that are left. Its precondition is that count is at least 1 and at most the units that the stock holds. A call that breaks the precondition raises ValueError and leaves the stock unchanged."

if [ "$live_ran" -eq 1 ]; then
  spec="$(spec_of_sample)"
  assert_file "the spec file" "${spec:-specs/<feature>/spec.md}"

  # AC-74-1: the names of the level-2 headings outside fenced code blocks.
  others="$(awk '
    /^[ \t]*(```|~~~)/ { fence = !fence; next }
    fence { next }
    /^## / {
      name = substr($0, 4)
      sub(/^[ \t]+/, "", name)
      sub(/[ \t]+$/, "", name)
      if (name != "Definitions" && name != "Acceptance criteria" && name != "Behavior contracts") print name
    }
  ' "${spec:-/dev/null}" | paste -sd ',' -)"
  assert_eq "AC-74-1: the level-2 headings of the spec file with another name" "" "$others"

  # AC-74-2: the lines of the report whose text is Assumptions. The text of a
  # line is the line without the characters # * _ and the backtick, without the
  # spaces at its ends, and without one colon at its end. Case does not count.
  if [ -n "${report:-}" ]; then
    lines="$(printf '%s\n' "$report" | awk '
      {
        line = $0
        gsub(/[#*_`]/, "", line)
        sub(/^[ \t]+/, "", line)
        sub(/[ \t]+$/, "", line)
        sub(/:$/, "", line)
        if (tolower(line) == "assumptions") count++
      }
      END { print count + 0 }
    ')"
    assert_eq "AC-74-2: the lines of the report whose text is Assumptions" "0" "$lines"
  else
    fail "AC-74-2: the run ended without a report"
  fi
fi

live_end
