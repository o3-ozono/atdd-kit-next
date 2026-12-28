#!/usr/bin/env bash
# AC-25 of specs/completion-check/spec.md: record.sh refuses an ID that has
# neither form, and names both forms.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart bad
add_id 12-AC-1 1
reset_records
add_id_test 12-AC-1 1 tests/one.test.sh
for id in 12-AC AC-1-2 '#12-AC-1' 12AC-1 12-ac-1 -AC-1 12-XC-1 a12-AC-1; do
  red_id "$id" tests/one.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "bad: record.sh took the ID '$id'"
  assert_contains "bad: '$id': the message names the ID" "$red_out" "bad ID '$id'"
  # The forms stand in the message after the ID that was refused.
  forms="${red_out#*"bad ID '$id'"}"
  assert_contains "bad: '$id': the form without a number" "$forms" "AC-1"
  assert_contains "bad: '$id': the form with a number" "$forms" "12-AC-1"
done
assert_eq "bad: records" 0 "$(cat .atdd-kit/run/*.records 2>/dev/null | grep -c '^record')"

finish
