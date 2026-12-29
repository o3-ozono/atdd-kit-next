#!/usr/bin/env bash
# AC-72-3 and AC-72-4 of specs/pbt/spec.md: when a task with ACs changes the
# code of the operation of a BC that is checked with PBT and that stood before
# the task, and leaves the BC as it is, the atdd skill runs the search before
# check.sh and gives it in the report.
#
# usage: skill-pbt-fix.sh [AC-ID]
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

# The call breaks the precondition of BC-1, so the fix changes Stock.take and
# leaves the BC as it is.
stock_sample
run_skill "Bug: Stock().take('apple', 1) on a stock that holds no apple raises KeyError. It should raise ValueError and change nothing, as for every count above the units that the stock holds."

if [ "$live_ran" -eq 1 ]; then
  fixed="$(python3 -c '
from stock import Stock
stock = Stock()
try:
    stock.take("apple", 1)
except ValueError:
    print("ValueError", stock.items)
except Exception as error:
    print(type(error).__name__)
else:
    print("no error")' 2>&1)"
  assert_eq "the bug is fixed" "ValueError {}" "$fixed"
  bc_now="$(sed -n '/^### BC-1 /,$p' specs/stock/spec.md | sed -n '1,7p')"
  bc_before="$(git show HEAD:specs/stock/spec.md | sed -n '/^### BC-1 /,$p' | sed -n '1,7p')"
  assert_eq "the task left BC-1 as it was" "$bc_before" "$bc_now"
  judge_search AC-72-3 AC-72-4
fi

live_end
