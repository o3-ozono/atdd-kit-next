#!/usr/bin/env bash
# AC-114-10 of specs/spec-approval/spec.md: while the settings ask for a page and
# the page is missing or not current, record.sh approve leaves the approval as it
# is, exits with 1, and prints the command that builds the page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# assert_red <name> <code>: record.sh red for AC-1 exits with the code.
assert_red() {
  try red "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  assert_eq "$1" "$2" "$try_code"
}

for value in local artifact; do
  new_cart "page-$value"
  add_ac 1
  add_test 1 tests/one.test.sh
  project_waits "spec_page: $value"
  reset_records

  approve
  assert_eq "$value, no page: exit code" 1 "$approve_code"
  assert_contains "$value, no page: the command that builds the page" "$approve_out" "page.py' '$spec'"
  build_page
  assert_red "$value, no page: the ACs are still not approved" 1
  assert_contains "$value, no page: the message of record.sh red" "$try_out" "not approved"

  approve
  assert_eq "$value, a current page: exit code" 0 "$approve_code"
  assert_red "$value, a current page: a test is recorded" 0

  # The page is older than the spec file. The first approval still counts.
  cp "$spec" spec.kept
  reword 1
  approve
  assert_eq "$value, an older page: exit code" 1 "$approve_code"
  assert_contains "$value, an older page: the command that builds the page" "$approve_out" "page.py' '$spec'"
  mv spec.kept "$spec"
  assert_red "$value, an older page: the text that was approved before still counts" 0
done

# Without Python 3 no page can be built, so the approval needs none.
new_cart no-python
add_ac 1
project_waits 'spec_page: local'
reset_records
export ATDD_KIT_PYTHON=no-such-python-command
approve
assert_eq "no Python 3: exit code" 0 "$approve_code"
unset ATDD_KIT_PYTHON

finish
