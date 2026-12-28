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

refused no-issue-number AC-12 AC-12-1
refused longer-number AC-12-1 AC-12-10
refused longer-issue-number AC-1-2 AC-12-2
refused shorter-id AC-12-1 AC-12
refused other-issue AC-12-1 AC-2-1
refused inside-a-word AC-12-1 xAC-12-1
refused after-a-hyphen AC-12-1 B-AC-12-1

finish
