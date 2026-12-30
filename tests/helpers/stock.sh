# A sample project that already has a BC checked with PBT, for the tests that
# run the atdd skill with `claude -p` on it. Source assert.sh and live.sh first.

# The verdict of a run also depends on this file, so add it to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  { live_key_base; cat "$root/tests/helpers/stock.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# need_hypothesis: put a python3 that has Hypothesis first in PATH, or skip the
# test. Hypothesis is looked for in python3 itself, then in tests/.live-cache/venv.
need_hypothesis() {
  stock_venv="$root/tests/.live-cache/venv"
  if python3 -c 'import hypothesis' 2>/dev/null; then
    return 0
  fi
  if [ -x "$stock_venv/bin/python3" ] && "$stock_venv/bin/python3" -c 'import hypothesis' 2>/dev/null; then
    PATH="$stock_venv/bin:$PATH"
    export PATH
    return 0
  fi
  echo "SKIP: $(basename "$0" .sh) needs Hypothesis. Install it with: python3 -m venv tests/.live-cache/venv && tests/.live-cache/venv/bin/pip install hypothesis"
  exit 0
}

# stock_sample: create the sample, commit it, and stay in it. Stock.take has the
# BC-1 of specs/stock/spec.md, and test_stock_properties.py holds its property
# tests. The profile "kept" fixes the seed, and the profile "search" is the search.
#
# The run of the skill changes stock.py and runs the tests in ways that the
# transcript does not show reliably: one command can edit the file with a
# script and run the tests. So the function also puts a command python3 first
# in PATH. Each time that command starts Python with HYPOTHESIS_PROFILE=search
# in a folder with stock.py, it first adds the hash of stock.py to
# "$work/search.log". The log tells which code each search saw.
stock_sample() {
  new_sample
  mkdir -p specs/stock
  cat > stock.py <<'PY'
"""Stock of a small shop."""


class Stock:
    def __init__(self):
        self.items = {}

    def add(self, name, count):
        if count < 1:
            raise ValueError("count must be 1 or more")
        self.items[name] = self.items.get(name, 0) + count

    def take(self, name, count):
        """Remove count units of the item and return the units that are left."""
        if count < 1:
            raise ValueError("count must be 1 or more")
        if count > self.items[name]:
            raise ValueError("count is more than the units that the stock holds")
        self.items[name] = self.items[name] - count
        return self.items[name]
PY
  cat > test_stock.py <<'PY'
import unittest

from stock import Stock


class StockTest(unittest.TestCase):
    def test_add(self):
        stock = Stock()
        stock.add("apple", 3)
        self.assertEqual(stock.items["apple"], 3)

    def test_take_returns_the_units_that_are_left(self):
        stock = Stock()
        stock.add("apple", 3)
        self.assertEqual(stock.take("apple", 2), 1)

    def test_take_rejects_a_count_above_the_units(self):
        stock = Stock()
        stock.add("apple", 3)
        with self.assertRaises(ValueError):
            stock.take("apple", 4)
        self.assertEqual(stock.items, {"apple": 3})


if __name__ == "__main__":
    unittest.main()
PY
  cat > test_stock_properties.py <<'PY'
"""Property tests of BC-1 of specs/stock/spec.md.

The profile "kept" fixes the seed. It is the default.
The profile "search" generates 1,000 inputs for each test without a fixed seed:
    HYPOTHESIS_PROFILE=search python3 -m unittest test_stock_properties
"""
import os
import unittest

from hypothesis import example, given, settings
from hypothesis import strategies as st

from stock import Stock

settings.register_profile("kept", derandomize=True)
settings.register_profile("search", max_examples=1000, derandomize=False)
settings.load_profile(os.environ.get("HYPOTHESIS_PROFILE", "kept"))


@st.composite
def held_and_count(draw):
    """The units that the stock holds, and a count that the precondition allows."""
    held = draw(st.integers(min_value=1, max_value=1000))
    count = draw(st.integers(min_value=1, max_value=held))
    return held, count


class TakeProperties(unittest.TestCase):
    # BC-1 postcondition
    @given(held_and_count())
    @example((1, 1))
    @example((1000, 1000))
    def test_take_removes_count_units_and_returns_the_rest(self, pair):
        held, count = pair
        stock = Stock()
        stock.add("apple", held)
        left = stock.take("apple", count)
        self.assertEqual(left, held - count)
        self.assertEqual(stock.items["apple"], held - count)

    # BC-1 invariant
    @given(held_and_count())
    @example((1, 1))
    @example((1000, 1000))
    def test_no_item_has_fewer_than_0_units(self, pair):
        held, count = pair
        stock = Stock()
        stock.add("apple", held)
        stock.take("apple", count)
        self.assertTrue(all(units >= 0 for units in stock.items.values()))


if __name__ == "__main__":
    unittest.main()
PY
  cat > specs/stock/spec.md <<'MD'
# stock

## Definitions

- A count is a whole number of units.

## Acceptance criteria

### AC-1
WHEN a caller takes a count of units of an item, and the count is at least 1 and at most the units of the item that the stock holds, `Stock.take` SHALL remove that count of units and return the units that are left.

Layer: Unit Test

### AC-2
IF a caller takes a count of units that is below 1 or above the units of the item that the stock holds, THEN `Stock.take` SHALL raise `ValueError` and change nothing.

Layer: Unit Test

## Behavior contracts

### BC-1 Stock.take(name, count)
- Precondition: the count is at least 1 and at most the units of the item that the stock holds.
- Postcondition: the stock holds count fewer units of the item, and the call returns the units of the item that are left.
- Invariant: no item of the stock has fewer than 0 units.

Check: PBT
ACs in range: AC-1
ACs out of range: AC-2
MD
  printf 'hypothesis\n' > requirements-dev.txt
  # No line pbt_library: the project has a PBT library.
  printf 'spec_language: en\nspec_page: none\n' > .atdd-kit/config.yml
  save_report_flow
  commit_sample
  stock_python="$(command -v python3)"
  mkdir -p "$work/bin"
  cat > "$work/bin/python3" <<SH
#!/bin/sh
if [ "\${HYPOTHESIS_PROFILE:-}" = search ] && [ -f stock.py ]; then
  { sha256sum stock.py 2>/dev/null || shasum -a 256 stock.py; } | cut -d ' ' -f 1 >> "$work/search.log"
fi
exec "$stock_python" "\$@"
SH
  chmod +x "$work/bin/python3"
  cp "$work/bin/python3" "$work/bin/python"
  PATH="$work/bin:$PATH"
  export PATH
}

# judge_search <ID of the run> <ID of the report>: the run ran the search on
# the code as it is at the end of the run and before check.sh printed its
# result, and the report gives 1,000 as the number of inputs.
# A step runs the search when it is a command that sets HYPOTHESIS_PROFILE to
# search. When one command runs the search and check.sh, the search stands first.
judge_search() {
  # check.sh prints its result at the start of a line. A reference file of the skill
  # names the result inside a sentence, and reading that file is not a run of check.sh.
  check_step="$(python3 "$transcript_py" step-of "$transcript" '(?m)^Result: (not )?complete')"
  [ -n "$check_step" ] || fail "$1: no step of the run printed the result of check.sh"
  search_step="$(awk -F '\t' -v last="${check_step:-0}" '
    $2 == "Bash" && $3 != "refused" && $1 <= last {
      at = match($4, /HYPOTHESIS_PROFILE=["\047]?search/)
      if (!at) next
      if ($1 == last) {
        ran = match($4, /check[.]sh/)
        if (!ran || ran < at) next
      }
      print $1
      exit
    }' "$work/steps")"
  if [ -n "$check_step" ] && [ -n "$search_step" ]; then
    pass
  else
    fail "$1: no command ran the search (HYPOTHESIS_PROFILE=search) before check.sh ran (check.sh ran in step ${check_step:-none})"
  fi
  code_now="$({ sha256sum "$proj/stock.py" 2>/dev/null || shasum -a 256 "$proj/stock.py"; } | cut -d ' ' -f 1)"
  if [ -n "$code_now" ] && grep -qx "$code_now" "$work/search.log" 2>/dev/null; then
    pass
  else
    fail "$1: no search ran on stock.py as it is at the end of the run (searches that ran: $(grep -c . "$work/search.log" 2>/dev/null || echo 0))"
  fi
  if printf '%s' "$report" | grep -Eq '1,?000'; then
    pass
  else
    fail "$2: the report does not give 1,000 as the number of inputs of the search"
  fi
}
