#!/usr/bin/env bash
# AC-34-1 of specs/spec-page/spec.md: with spec_page: none, the atdd skill tells
# the user the path of the spec file before it writes the first test.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

# new_sample sets spec_page: none.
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
# The request leaves nothing to ask: a run that stops with a question writes no test.
run_skill "Add receipt(items) to receipt.py. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  first_test="$(first_step "$writes_test")"
  [ -n "$first_test" ] || fail "no step of the run wrote a test file"
  spec="$(spec_of_sample)"
  [ -n "$spec" ] || fail "AC-34-1: the run left no spec file"
  # The path from the project root, such as specs/receipt/spec.md.
  path="${spec#"$proj"/}"
  # A step writes the spec file when it writes or edits it with the tools Write
  # and Edit, or when it is a command that redirects to the file.
  wrote="$(first_step '((kind == "Write" || kind == "Edit") && detail ~ /spec[.]md$/) || (kind == "Bash" && detail ~ /(>|tee)[^|;&]*spec[.]md/)')"
  [ -n "$wrote" ] || fail "AC-34-1: no step of the run wrote the spec file"
  told="$(awk -F '\t' -v wrote="${wrote:-999999}" -v path="$path" '$1 > wrote && $2 == "text" && index($4, path) { print $1; exit }' "$work/steps")"
  before "AC-34-1: a text gave the path of the spec file ($path) after the spec file was written and before the first test was written" "$told" "$first_test"
fi

live_end
