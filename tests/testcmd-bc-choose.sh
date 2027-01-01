#!/usr/bin/env bash
# BC-117-2 of specs/test-commands/spec.md: when check.sh chooses the command, it
# runs that command one time and no other command of the settings, says that all
# tests were not run after a selection command, never answers complete after the
# command failed, and prints `Slow run:` only after a slow run of the command of
# `test_command` while `test_select_command` is not set.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# example <name> <value of test_select_command, or - for no line> <exit code of
# every.sh> <exit code of select.sh> <ran: every|select> <complete: yes|no>
example() {
  local label="BC-117-2: $1" other
  verified_cart "$1"
  set_lines 'test_command: sh every.sh'
  [ "$2" = - ] || set_lines "test_select_command: $2"
  echo "$3" > every.rc
  echo "$4" > select.rc
  run_chosen "$spec"
  other=every
  [ "$5" = every ] && other=select
  assert_eq "$label: the runs of the command that check.sh chooses" 1 "$(runs_of "$5")"
  assert_eq "$label: the runs of the other command of the settings" 0 "$(runs_of "$other")"
  if [ "$5" = select ]; then
    has_line "$label: the line of all tests" "$out" "All tests: not run"
    assert_contains "$label: the line of all tests names the command" "$(line_with "$out" "All tests: not run")" "sh every.sh"
  else
    no_line "$label: no line says that all tests were not run" "$out" "All tests: not run"
  fi
  if [ "$6" = yes ]; then
    assert_eq "$label: exit code" 0 "$code"
    has_line "$label: the result" "$out" "Result: complete"
  else
    assert_eq "$label: exit code" 1 "$code"
    no_line "$label: no result complete" "$out" "Result: complete"
    has_line "$label: the result" "$out" "Result: not complete"
  fi
  no_line "$label: no line of a slow run" "$out" "Slow run:"
}

example every-passes - 0 7 every yes
example every-fails - 5 0 every no
example select-passes 'sh select.sh' 7 0 select yes
example select-fails 'sh select.sh' 0 6 select no
example none-passes none 0 7 every yes
example none-fails none 1 0 every no
example quoted-select '"sh select.sh"' 7 0 select yes

# The command that check.sh chooses runs one time, also when a recorded test
# has the same command.
verified_cart same-command
set_lines 'test_command: sh tests/one.test.sh'
run_chosen "$spec"
assert_eq "BC-117-2: the same command as a recorded test: exit code" 0 "$code"
assert_eq "BC-117-2: the same command as a recorded test: its runs" 1 "$(runs_of ac)"

# slow <name> <value of test_select_command, or -> <limit> <seconds of every.sh>
# <seconds of select.sh> <line: yes|no>
slow() {
  local label="BC-117-2: slow run, $1"
  verified_cart "slow-$1"
  set_lines 'test_command: sh every.sh'
  [ "$2" = - ] || set_lines "test_select_command: $2"
  echo "$4" > every.wait
  echo "$5" > select.wait
  ATDD_KIT_SLOW_SECONDS="$3"
  export ATDD_KIT_SLOW_SECONDS
  run_chosen "$spec"
  unset ATDD_KIT_SLOW_SECONDS
  assert_eq "$label: exit code" 0 "$code"
  if [ "$6" = yes ]; then
    has_line "$label: the line" "$out" "Slow run:"
  else
    no_line "$label: no line" "$out" "Slow run:"
  fi
}

slow over-the-limit - 0 2 0 yes
slow within-the-limit - 100 1 0 no
slow selection-command 'sh select.sh' 0 0 2 no
slow none none 0 2 0 no
# A value of the environment variable that is no number leaves the limit at 180.
slow limit-with-a-letter - 0x 2 0 no
slow limit-with-a-sign - -1 2 0 no
# Digits with a zero in front are a decimal number: 08 is 8.
slow limit-08 - 08 2 0 no
slow limit-00 - 00 2 0 yes

finish
