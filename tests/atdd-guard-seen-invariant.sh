#!/usr/bin/env bash
# BC-1 of specs/completion-check/spec.md, checked with examples: record.sh guard
# records a guard for a spec file when every test file is in the last commit, or
# when record.sh broken recorded a run for the guards of the spec file with the
# same command and the same test files. It never records a guard with a test
# file that is not in the last commit without such a run, and check.sh never
# says that the tests of a guard failed against broken code without such a run.
#
# Each example is one bug fix with one guarding test in tests/total.test.sh.
#   state of the test file:
#     committed   the last commit holds the file as it is
#     untracked   the file was added after the last commit
#     changed     the last commit holds the file, and a line was added to it
#     no-commit   the project has no commit
#   run that record.sh broken recorded before the guard:
#     none        no run
#     same        a run with the same command and the same test file
#     command     a run with another command
#     stale       a run with the same command, and the file changed after it
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# example <state> <run> <recorded|refused>
example() {
  local state="$1" run="$2" want="$3" name="$1-$2" rows row
  new_cart "$name"
  touch works-total
  case "$state" in
    committed)
      add_guard_test total tests/total.test.sh
      commit_all "before the task"
      ;;
    untracked)
      commit_all "before the task"
      add_guard_test total tests/total.test.sh
      ;;
    changed)
      add_guard_test total tests/total.test.sh
      commit_all "before the task"
      printf '# one more check\n' >> tests/total.test.sh
      ;;
    no-commit) add_guard_test total tests/total.test.sh ;;
  esac
  add_ac 1
  reset_records
  add_test 1 tests/bug.test.sh
  red 1 tests/bug.test.sh
  case "$run" in
    same) see_guard_broken total tests/total.test.sh ;;
    command) see_guard_broken total tests/total.test.sh 'sh tests/total.test.sh && true' ;;
    stale)
      see_guard_broken total tests/total.test.sh
      printf '# a later line\n' >> tests/total.test.sh
      ;;
  esac
  guard tests/total.test.sh
  touch impl-1
  run_check "$spec" --all 'sh all.sh'
  rows="$(printf '%s\n' "$out" | grep -c '^guard-[0-9]')"
  row="$(printf '%s\n' "$out" | grep '^guard-1 ')"
  if [ "$want" = recorded ]; then
    assert_eq "$name: exit code of the guard record" 0 "$guard_code"
    # Postcondition: check.sh lists one more guard.
    assert_eq "$name: guards that check.sh lists" 1 "$rows"
    assert_eq "$name: state of the guard" "verified" "$(state_of guard-1)"
    # Invariant: the row names the run only when record.sh guard found one.
    if [ "$run" = same ]; then
      assert_contains "$name: the row names the run" "$row" "failed against broken code"
    else
      assert_not_contains "$name: the row names no run" "$row" "broken code"
    fi
  else
    # Invariant: no guard with a test file that is not in the last commit
    # without the run.
    assert_eq "$name: exit code of the guard record" 1 "$guard_code"
    assert_eq "$name: guard records" 0 "$(records_of guard -)"
    assert_eq "$name: guards that check.sh lists" 0 "$rows"
  fi
  # Invariant: the AC that was recorded as red is verified in both cases.
  assert_eq "$name: state of the AC" "verified" "$(state_of AC-1)"
}

example committed none    recorded
example committed same    recorded
example committed command recorded
example committed stale   refused
example untracked none    refused
example untracked same    recorded
example untracked command refused
example untracked stale   refused
example changed   none    refused
example changed   same    recorded
example changed   command refused
example changed   stale   refused
example no-commit none    refused
example no-commit same    recorded
example no-commit stale   refused

finish
