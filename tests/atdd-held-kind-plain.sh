#!/usr/bin/env bash
# A regression test for the kind in the message of record.sh held
# (specs/completion-check/spec.md): for a new ID without the number of an
# issue, the message names the kind of the ID, AC or BC.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# held_id <ID> <file>: record a test as held under a full ID.
held_id() {
  held_out="$(bash "$record" held "$spec" "$1" "$2" -- "sh $2" 2>&1)"
  held_code=$?
}

new_reworded plain
add_id AC-3 3
add_id BC-4 4
add_id_test AC-3 3 tests/three.test.sh
add_id_test BC-4 4 tests/four.test.sh
touch impl-3 impl-4

held_id AC-3 tests/three.test.sh
assert_eq "AC: exit code" 1 "$held_code"
assert_contains "AC: the kind" "$held_out" "A new AC needs red"
assert_eq "AC: held records" 0 "$(records_of held AC-3)"

held_id BC-4 tests/four.test.sh
assert_eq "BC: exit code" 1 "$held_code"
assert_contains "BC: the kind" "$held_out" "A new BC needs red"
assert_eq "BC: held records" 0 "$(records_of held BC-4)"

finish
