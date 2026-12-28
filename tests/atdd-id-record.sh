#!/usr/bin/env bash
# AC-21 of specs/completion-check/spec.md: record.sh records a test for an ID
# that has an issue number in front.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart record
add_id 12-AC-1 1
add_id 12-BC-1 2
reset_records
add_id_test 12-AC-1 1 tests/one.test.sh
red_id 12-AC-1 tests/one.test.sh
assert_eq "AC: exit code" 0 "$red_code"
assert_contains "AC: message" "$red_out" "Recorded red for 12-AC-1"
assert_eq "AC: red records" 1 "$(records_of red 12-AC-1)"

add_id_test 12-BC-1 2 tests/two.test.sh
red_id 12-BC-1 tests/two.test.sh
assert_eq "BC: exit code" 0 "$red_code"
assert_eq "BC: red records" 1 "$(records_of red 12-BC-1)"

# A mark before the ID, as in "#12-AC-1", does not hide it.
new_cart mark
add_id 12-AC-1 1
reset_records
printf '# covers #12-AC-1.\n[ -f impl-1 ] || exit 1\n' > tests/one.test.sh
red_id 12-AC-1 tests/one.test.sh
assert_eq "mark: exit code" 0 "$red_code"
assert_eq "mark: red records" 1 "$(records_of red 12-AC-1)"

finish
