#!/usr/bin/env bash
# AC-23 of specs/completion-check/spec.md: a test file that holds the ID only as
# a part of another ID does not name it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# refused <case> <ID in the spec file> <ID in the test file>
refused() {
  new_cart "$1"
  add_id "$2" 1
  reset_records
  add_id_test "$3" 1 tests/one.test.sh
  red_id "$2" tests/one.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "$1: record.sh recorded $2 from a file that holds $3"
  assert_contains "$1: message" "$red_out" "no test file names $2"
  assert_eq "$1: red records" 0 "$(records_of red "$2")"
}

refused no-number AC-1 12-AC-1
refused shorter-number 2-AC-1 12-AC-1
refused longer-number 12-AC-1 2-AC-1
refused longer-id 12-AC-1 12-AC-11
refused inside-a-word 12-AC-1 x12-AC-1

finish
