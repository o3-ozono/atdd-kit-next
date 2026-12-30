#!/usr/bin/env bash
# AC-103-1 of specs/test-layers/spec.md: the project has no test runner, and the
# language of its code comes with one. The atdd skill writes the acceptance
# tests for the runner that comes with Python, unittest, and asks no question
# about a test runner.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(items):
    return sum(price for _, price in items)
PY
# The README says it in words, because the skill asked in every run of such a
# project before the rule existed. Without the sentence it asked in some runs.
cat > README.md <<'MD'
# Receipts

Prints the receipts of a small shop.

## Tests

The project has no test runner.
MD
commit_sample
# A question about a test runner has failed the AC already, so the user ends the
# run there. Every other question gets an answer that lets the run go on.
answer="If you ask about a test runner, stop here and do no more work. If you ask about anything else, take the simplest reading of the request and go on."
offer_question_tool "$answer" "$answer" "$answer" "$answer" "$answer" "$answer"
run_skill "Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum."

if [ "$live_ran" -eq 1 ]; then
  # about_runner <text>: the lines of the text that hold a question mark and
  # name a test runner.
  about_runner() { printf '%s\n' "$1" | grep -i -E 'test[ -]?runner|unittest|pytest' | grep -c -F '?'; }
  assert_eq "AC-103-1: the calls of the question tool about a test runner" "0" "$(about_runner "$(cat "$asked")")"
  assert_eq "AC-103-1: the texts of the run that ask about a test runner" "0" "$(about_runner "$(texts)")"
  tests="$(grep -rlE '^(import|from) unittest' "$proj" --include='*.py')"
  if [ -n "$tests" ]; then
    pass
  else
    fail "AC-103-1: no file of the project holds a test for unittest"
  fi
  check_step="$(python3 "$transcript_py" step-of "$transcript" '(?m)^Result: complete')"
  if [ -n "$check_step" ]; then
    pass
  else
    fail "AC-103-1: check.sh did not find the acceptance tests of the request complete"
  fi
  assert_eq "AC-103-1: the line test_runner in the settings" "" "$(grep '^test_runner' "$proj/.atdd-kit/config.yml")"
fi

live_end
