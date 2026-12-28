#!/usr/bin/env bash
# 14-AC-1 of specs/completion-check/spec.md: when record.sh held refuses a new
# ID that carries the number of an issue in front, the message names the kind
# of the ID, AC or BC, and not the number.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# held_id <ID> <file>: record a test as held under a full ID.
held_id() {
  held_out="$(bash "$record" held "$spec" "$1" "$2" -- "sh $2" 2>&1)"
  held_code=$?
}

new_reworded numbered
add_id 12-AC-1 3
add_id 12-BC-1 4
add_id_test 12-AC-1 3 tests/three.test.sh
add_id_test 12-BC-1 4 tests/four.test.sh
touch impl-3 impl-4

held_id 12-AC-1 tests/three.test.sh
assert_eq "AC: exit code" 1 "$held_code"
assert_contains "AC: the kind" "$held_out" "A new AC needs red"
assert_not_contains "AC: the number is no kind" "$held_out" "A new 12 needs red"
assert_contains "AC: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "AC: held records" 0 "$(records_of held 12-AC-1)"

held_id 12-BC-1 tests/four.test.sh
assert_eq "BC: exit code" 1 "$held_code"
assert_contains "BC: the kind" "$held_out" "A new BC needs red"
assert_not_contains "BC: the number is no kind" "$held_out" "A new 12 needs red"
assert_contains "BC: nothing was recorded" "$held_out" "Nothing was recorded"
assert_eq "BC: held records" 0 "$(records_of held 12-BC-1)"

finish
