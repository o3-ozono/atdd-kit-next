#!/usr/bin/env bash
# AC-52-1 of specs/completion-check/spec.md: when the call of mktemp with which
# check.sh creates its folder for temporary files fails, check.sh runs no
# recorded command and not the command for all tests, writes a line that names
# the cause to the standard error, writes no line that starts with "Result:",
# and exits with the code 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/tmpdir.sh"

use_tmpdir "$work/tmpdir" "$work/bin" "$work/made"

# Each command adds a line to a file, so that its runs can be counted.
ATDD_RUNS="$work/runs"
export ATDD_RUNS
cmd_of() { printf 'echo run >> "$ATDD_RUNS"; sh %s' "$1"; }
runs() { cat "$ATDD_RUNS" 2>/dev/null | wc -l | tr -d ' '; }

# refused <label> <argument of check.sh>...: run check.sh while mktemp fails.
# Then run the same call while mktemp works: a call that runs its commands and
# answers then was stopped by mktemp alone.
refused() {
  local label="$1" before code
  shift
  before="$(runs)"
  MKTEMP_FAIL=1 bash "$check" "$@" > "$work/stdout" 2> "$work/stderr"
  code=$?
  assert_eq "$label: exit code while mktemp fails" 2 "$code"
  assert_eq "$label: runs of a command while mktemp fails" "$before" "$(runs)"
  if grep -q '^check\.sh:.*cannot create a folder for temporary files' "$work/stderr"; then
    pass
  else
    fail "$label: the standard error has no line with the cause"
  fi
  if cat "$work/stdout" "$work/stderr" | grep -q '^Result:'; then
    fail "$label: a line starts with Result: while mktemp fails"
  else
    pass
  fi
  bash "$check" "$@" > "$work/stdout" 2>&1
  code=$?
  assert_eq "$label: exit code while mktemp works" 0 "$code"
  if [ "$(runs)" -gt "$before" ]; then pass; else fail "$label: the call runs no command while mktemp works"; fi
  if grep -q '^Result: complete' "$work/stdout"; then pass; else fail "$label: no answer while mktemp works"; fi
}

# A task with one AC, whose test was recorded as red and passes now.
new_cart project
add_ac 1
reset_records
add_test 1 tests/one.test.sh
bash "$record" red "$spec" AC-1 tests/one.test.sh -- "$(cmd_of tests/one.test.sh)" >/dev/null 2>&1
touch impl-1
refused "spec file" "$spec" --all "$(cmd_of all.sh)"

# A change that keeps the behavior, with a guard that has a name.
touch works-total
add_guard_test total tests/total.test.sh
bash "$record" reset --guard tidy >/dev/null 2>&1
bash "$record" guard tidy tests/total.test.sh -- "$(cmd_of tests/total.test.sh)" >/dev/null 2>&1
refused "named guard" --guard tidy --all "$(cmd_of all.sh)"

finish
