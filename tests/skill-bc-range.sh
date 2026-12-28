#!/usr/bin/env bash
# AC-30 of specs/spec-page/spec.md: the atdd skill writes into the spec file
# which ACs lie in the range of each BC and which lie outside its preconditions.
set -u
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
  # One line for each BC: <ID> <in range: IDs that are ACs of the file> <out of range: the same>
  lists="$(awk '
    /^### AC-[0-9]+/ { acs[substr($2, 1)] = 1 }
    /^### BC-[0-9]+/ { bc = $2; order[++count] = bc }
    bc != "" && /^ACs in range:/ { inside[bc] = $0 }
    bc != "" && /^ACs out of range:/ { outside[bc] = $0 }
    function known(line,   n, i, part, found) {
      sub(/^[^:]*:/, "", line)
      n = split(line, part, /[ ,]+/)
      found = 0
      for (i = 1; i <= n; i++) if (part[i] in acs) found++
      return found
    }
    END { for (i = 1; i <= count; i++) print order[i], known(inside[order[i]]), known(outside[order[i]]) }
  ' "${spec:-/dev/null}")"
  [ -n "$lists" ] || fail "AC-30: the spec file has no BC"
  without="$(printf '%s\n' "$lists" | awk '$2 == 0 { print $1 }' | paste -sd ' ' -)"
  assert_eq "AC-30: BCs without ACs in the line 'ACs in range:'" "" "$without"
  outside="$(printf '%s\n' "$lists" | awk '$3 > 0' | wc -l | tr -d ' ')"
  if [ "$outside" -gt 0 ]; then pass; else fail "AC-30: no BC has a line 'ACs out of range:', and the request has a call that breaks a precondition"; fi
fi

live_end
