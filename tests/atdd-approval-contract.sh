#!/usr/bin/env bash
# BC-114-1 of specs/spec-approval/spec.md: after record.sh approve, the spec file is
# not open until an AC or a BC is added, changed, or removed. While it is open,
# record.sh writes no record of a test for it, and check.sh never answers complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# is_open: "yes" when record.sh records no test and check.sh does not answer
# complete, "no" when both work, and what they did in every other case.
is_open() {
  records_before="$(all_records)"
  rm -f impl-1
  try red "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  added="$(($(all_records) - records_before))"
  touch impl-1
  run_check "$spec" --no-all
  case "$added $(result)" in
    "0 Result: not complete") echo yes ;;
    "1 Result: complete") echo no ;;
    *) echo "$added new records, $(result)" ;;
  esac
}

new_cart contract
add_ac 1
add_test 1 tests/one.test.sh
project_waits
reset_records
assert_eq "before any approval" yes "$(is_open)"
approve
assert_eq "after the approval" no "$(is_open)"
assert_eq "after the approval, asked again" no "$(is_open)"

# Each change opens the spec file, and the next approval closes it.
n=0
for change in "add_id BC-1 1" "add_id BC-2 1" "drop_bc 2" "reword 1" "add_not_verified" "touch_spec" "reword_bc"; do
  n=$((n + 1))
  case "$change" in
    "drop_bc 2") sed '/^### BC-2 /,$d' "$spec" > spec.new && mv spec.new "$spec" ;;
    add_not_verified) printf '\n### AC-9\nThe system SHALL look calm.\n\nNot verified: No test can decide it.\nSteps: Look at it.\n' >> "$spec" ;;
    reword_bc) sed 's/Postcondition: the system shows 1/Postcondition: the system shows 1 once/' "$spec" > spec.new && mv spec.new "$spec" ;;
    *) $change ;;
  esac
  expected=yes
  # A line Layer: is no part of the terms.
  [ "$change" != touch_spec ] || expected=no
  assert_eq "change $n ($change)" "$expected" "$(is_open)"
  approve
  assert_eq "the approval after change $n ($change)" no "$(is_open)"
done

# After a reset, the earlier terms count again.
commit_all "first task"
reset_records
run_check "$spec" --all 'sh all.sh'
assert_eq "a reset without a change: the result" "Result: complete" "$(result)"
add_ac 5
reset_records
assert_eq "a reset with a new AC" yes "$(is_open)"

finish
