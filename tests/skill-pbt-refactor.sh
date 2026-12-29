#!/usr/bin/env bash
# AC-72-1 and AC-72-2 of specs/pbt/spec.md: when a behavior-preserving change
# changes the code of the operation of a BC that is checked with PBT, the atdd
# skill runs the search before check.sh --guard and gives it in the report.
#
# usage: skill-pbt-refactor.sh [AC-ID]
# With the ID of an AC, the exit code tells the result of that AC alone, so that
# record.sh red records an AC only from a run in which its own check failed.
# A failure that names no AC counts for every AC.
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
. "$root/tests/helpers/stock.sh"
need_hypothesis
live_begin

stock_sample
run_skill "Refactor Stock.take in stock.py: move its two checks of count into a private method _check_count(name, count) that take calls. Do not change the behavior."

if [ "$live_ran" -eq 1 ]; then
  if git diff --quiet -- stock.py; then fail "stock.py did not change"; else pass; fi
  if python3 -m unittest > "$work/tests.out" 2>&1; then
    pass
  else
    fail "the tests of the sample fail after the change"
    sed 's/^/    | /' "$work/tests.out" >&2
  fi
  judge_search AC-72-1 AC-72-2
fi

live_end
