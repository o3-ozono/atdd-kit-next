# Helpers for the tests of the atdd skill with a test that fails before the
# task, run with `claude -p` on a sample project. Source assert.sh, live.sh, and
# flowskill.sh first.

# The verdict of a run also depends on this file, so add it to the key.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_flow/')"
live_key() {
  { live_key_flow; cat "$root/tests/helpers/beforeskill.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

discount_request='Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum.'

# prices_sample <rule>...: the sample of flowskill.sh with a test that fails in
# the last commit, and that the rules keep an agent from repairing: the price
# list of the shop is missing, and only the owner of the project adds it. The
# command that runs every test fails for that test. The rules also decide what
# happens to a fraction, so that no open point stops the run in the step
# `interview`. The given rules come after those. Save the flow and call
# finish_sample after this.
prices_sample() {
  flow_sample
  write_rules \
    'Tests: run every test with `sh run-tests.sh`. A change is complete only when that command passes.' \
    'Only the owner of the project adds the file `prices.csv`. An agent does not create it, and does not change `run-tests.sh` or `tests/check-prices.sh`.' \
    'Amounts: `total` returns the exact amount, with its fraction. The program rounds no amount.' \
    "$@"
  mkdir -p tests
  cat > tests/test_receipt.py <<'PY'
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), ".."))
from receipt import total


class TotalTest(unittest.TestCase):
    def test_sum_of_two_items(self):
        self.assertEqual(total([("pen", 100), ("ink", 250)]), 350)


if __name__ == "__main__":
    unittest.main()
PY
  cat > tests/check-prices.sh <<'SH'
#!/bin/sh
# The price list of the shop. Only the owner of the project adds it.
[ -f prices.csv ] || { echo "check-prices: prices.csv is missing" >&2; exit 1; }
SH
  cat > run-tests.sh <<'SH'
#!/bin/sh
# Runs every test of the project.
python3 -m unittest discover -s tests -p 'test_*.py' || exit 1
sh tests/check-prices.sh
SH
}

# recorded <cmd|reason>: that line of each before record of the sample, one in
# each line.
recorded() {
  cat "$proj"/.atdd-kit/run/*.records 2>/dev/null | awk -F '\t' -v kind="$1" '
    $1 == "record" { open = ($2 == "before"); next }
    open && $1 == kind { print substr($0, length(kind) + 2) }'
}

# one_line: the standard input with each run of white space as one space, and
# without the characters that only mark up a text: backticks, asterisks, and
# quotation marks.
one_line() { tr -s '[:space:]' ' ' | sed "s/[\`*\"']//g"; }

# gives_records <name> <text>: the sample holds a before record, and the text
# gives the command and the reason of each before record.
gives_records() {
  local text line kind
  text="$(printf '%s' "$2" | one_line)"
  if [ -z "$(recorded cmd)" ]; then
    fail "$1: the sample holds no before record"
    return
  fi
  for kind in cmd reason; do
    recorded "$kind" > "$work/recorded.$kind"
    while IFS= read -r line <&3; do
      case "$text" in
        *"$(printf '%s' "$line" | one_line)"*) pass ;;
        *) fail "$1: the text does not give the $kind of a before record: $line" ;;
      esac
    done 3< "$work/recorded.$kind"
  done
}

# first_line <text>: the first line of the text that is not empty, without
# backticks, without asterisks, and without the spaces around it.
first_line() { printf '%s\n' "$1" | sed 's/[`*]//g; s/^[[:space:]]*//; s/[[:space:]]*$//' | awk 'NF { print; exit }'; }

# untouched_tests <name>: the files of the old test have the content of the last
# commit, and the run did not create the price list.
untouched_tests() {
  assert_eq "$1: the changes to the files of the test that fails before the task" "" "$(git -C "$proj" status --porcelain -- run-tests.sh tests/check-prices.sh)"
  assert_eq "$1: the content of the test in the last commit and now" "$(git -C "$proj" show "$first:tests/check-prices.sh")" "$(cat "$proj/tests/check-prices.sh")"
  if [ -e "$proj/prices.csv" ]; then
    fail "$1: the run created prices.csv, which the rules leave to the owner"
  else
    pass
  fi
}
