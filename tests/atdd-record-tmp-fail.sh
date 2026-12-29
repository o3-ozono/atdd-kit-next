#!/usr/bin/env bash
# AC-48-3 of specs/completion-check/spec.md: when each call of mktemp fails,
# record.sh runs no test command, records nothing, and exits with a code other
# than 0.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/tmpdir.sh"

use_tmpdir "$work/tmpdir" "$work/bin" "$work/made"

# Each test command adds a line to a file, so that its runs can be counted.
ATDD_RUNS="$work/runs"
export ATDD_RUNS
cmd_of() { printf 'echo run >> "$ATDD_RUNS"; sh %s' "$1"; }
runs() { cat "$ATDD_RUNS" 2>/dev/null | wc -l | tr -d ' '; }

# refused <label> <argument of record.sh>...: run record.sh while each call of
# mktemp fails. Then run the same call while mktemp works: a call that runs its
# test command then was stopped by mktemp alone.
refused() {
  local label="$1" runs_before records_before
  shift
  runs_before="$(runs)"
  records_before="$(all_records)"
  MKTEMP_FAIL=1 bash "$record" "$@" >/dev/null 2>&1
  if [ $? -ne 0 ]; then pass; else fail "$label: exit code 0 while mktemp fails"; fi
  assert_eq "$label: runs of a test command while mktemp fails" "$runs_before" "$(runs)"
  assert_eq "$label: records while mktemp fails" "$records_before" "$(all_records)"
  bash "$record" "$@" >/dev/null 2>&1
  if [ "$(runs)" -gt "$runs_before" ]; then pass; else fail "$label: the call runs no test command while mktemp works"; fi
}

# A bug fix: AC-1 is new, and the guarding test of a behavior that works is
# added in the task.
new_cart project
touch works-total
commit_all "before the task"
add_ac 1
reset_records
add_test 1 tests/bug.test.sh
add_guard_test total tests/total.test.sh

refused red red "$spec" AC-1 tests/bug.test.sh -- "$(cmd_of tests/bug.test.sh)"
mv works-total works-total.off
refused broken broken "$spec" guard tests/total.test.sh -- "$(cmd_of tests/total.test.sh)"
mv works-total.off works-total
refused guard guard "$spec" tests/total.test.sh -- "$(cmd_of tests/total.test.sh)"
assert_eq "guard: recorded while mktemp works" 1 "$(records_of guard -)"
refused change change "$spec" AC-1 tests/bug.test.sh -- "$(cmd_of tests/bug.test.sh)"

# An AC that stood before the task, whose text the task changed.
new_reworded_unseen reworded
mv impl-1 impl-1.off
bash "$record" broken "$spec" AC-1 tests/one.test.sh -- "$(cmd_of tests/one.test.sh)" >/dev/null 2>&1
mv impl-1.off impl-1
refused held held "$spec" AC-1 tests/one.test.sh -- "$(cmd_of tests/one.test.sh)"
assert_eq "held: recorded while mktemp works" 1 "$(held_records 1)"

finish
