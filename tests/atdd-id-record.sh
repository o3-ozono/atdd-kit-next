#!/usr/bin/env bash
# AC-21 of specs/completion-check/spec.md: record.sh records a test for an ID
# that carries an issue number.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart record
add_id AC-12-1 1
add_id BC-12-1 2
reset_records
add_id_test AC-12-1 1 tests/one.test.sh
red_id AC-12-1 tests/one.test.sh
assert_eq "AC: exit code" 0 "$red_code"
assert_contains "AC: message" "$red_out" "Recorded red for AC-12-1"
assert_eq "AC: red records" 1 "$(records_of red AC-12-1)"

add_id_test BC-12-1 2 tests/two.test.sh
red_id BC-12-1 tests/two.test.sh
assert_eq "BC: exit code" 0 "$red_code"
assert_eq "BC: red records" 1 "$(records_of red BC-12-1)"

# A mark before the ID, as in "#AC-12-1", does not hide it.
new_cart mark
add_id AC-12-1 1
reset_records
printf '# covers #AC-12-1.\n[ -f impl-1 ] || exit 1\n' > tests/one.test.sh
red_id AC-12-1 tests/one.test.sh
assert_eq "mark: exit code" 0 "$red_code"
assert_eq "mark: red records" 1 "$(records_of red AC-12-1)"

finish
