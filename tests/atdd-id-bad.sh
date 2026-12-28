#!/usr/bin/env bash
# AC-25 of specs/completion-check/spec.md: record.sh refuses an ID that has
# neither form, and prints an example of each of the two forms.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart bad
add_id AC-12-1 1
reset_records
add_id_test AC-12-1 1 tests/one.test.sh
for id in 12-AC-1 12-BC-1 AC-12- AC-1-2-3 '#AC-12-1' AC12-1 ac-12-1 -AC-1 XC-12-1 aAC-12-1 AC--1 AC-12-x; do
  red_id "$id" tests/one.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "bad: record.sh took the ID '$id'"
  assert_contains "bad: '$id': the message names the ID" "$red_out" "bad ID '$id'"
  # The examples stand in the message after the ID that was refused. Take each
  # whole ID from there: one that has no letter, digit, or hyphen right before it.
  forms="${red_out#*"bad ID '$id'"}"
  examples="$(printf '%s\n' "$forms" | grep -oE '(^|[^0-9A-Za-z-])(AC|BC)-[0-9]+(-[0-9]+)*' | sed -E 's/^[^AB]//')"
  printf '%s\n' "$examples" | grep -qE '^(AC|BC)-[0-9]+$' && pass || fail "bad: '$id': the message has no example without an issue number"
  printf '%s\n' "$examples" | grep -qE '^(AC|BC)-[0-9]+-[0-9]+$' && pass || fail "bad: '$id': the message has no example with an issue number"
  assert_not_contains "bad: '$id': no example with the number in front" "$forms" "12-AC-1"
done
assert_eq "bad: records" 0 "$(cat .atdd-kit/run/*.records 2>/dev/null | grep -c '^record')"

finish
