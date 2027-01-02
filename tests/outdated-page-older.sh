#!/usr/bin/env bash
# AC-119-10 of specs/outdated-tests/spec.md: while the project builds a page and
# the page is older than the outdated records, record.sh records no approval and
# no test for the spec file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# older <name>: the last call of try recorded nothing, because of the page.
older() {
  assert_eq "AC-119-10: $1: exit code" 1 "$try_code"
  assert_contains "AC-119-10: $1: the message" "$try_out" "older than the outdated records"
  assert_eq "AC-119-10: $1: the number of records" "$records_before" "$(all_records)"
}

# try_all <name>: every call that the AC names is refused.
try_all() {
  records_before="$(all_records)"
  try approve "$spec"
  older "$1: approve"
  try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  older "$1: red"
  try held "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  older "$1: held"
  try broken "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
  older "$1: broken"
  try broken "$spec" guard tests/total.test.sh -- 'sh tests/total.test.sh'
  older "$1: broken for a guard"
  try change "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  older "$1: change"
  try change "$spec" guard-1 tests/total.test.sh -- 'sh tests/total.test.sh'
  older "$1: change for a guard"
}

for value in local artifact; do
  # The project builds a page and does not wait for the approval.
  new_shop "older-$value"
  project_waits 'spec_approval: none' "spec_page: $value"
  add_ac 3
  add_test 3 tests/three.test.sh
  build_page
  try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  assert_eq "$value: a current page: red is recorded" 0 "$try_code"

  outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
  try_all "$value, a record after the page"
  build_page
  try change "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
  assert_eq "$value: the page was built again: a test is recorded" 0 "$try_code"

  outdated rewrite tests/one.test.sh 'another note for the same file'
  try_all "$value, a note that changed after the page"
  build_page
  outdated remove tests/one.test.sh 'another note for the same file'
  try_all "$value, an action that changed after the page"
  build_page
  try approve "$spec"
  assert_eq "$value: the page was built again: the approval is recorded" 0 "$try_code"
done

# A project that waits: after the approval, a changed note leaves the record
# approved, and the page is older.
new_shop older-waits
project_waits 'spec_page: local'
add_ac 3
add_test 3 tests/three.test.sh
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
build_page
approve
assert_eq "waiting: the approval with a current page" 0 "$approve_code"
outdated rewrite tests/one.test.sh 'another note for the same file'
try_all "waiting, a note that changed after the approval"

# A record that is not approved and an older page: the call says both.
outdated remove tests/two.test.sh 'checks step 2, which the task drops'
records_before="$(all_records)"
try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
older "waiting, a record that is not approved: red"
assert_contains "AC-119-6: waiting, an older page: the name of the record" "$try_out" "outdated-2"
try approve "$spec"
older "waiting, a record that is not approved: approve"
build_page
try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
assert_eq "waiting: the page is current, and the record is still not approved: exit code" 1 "$try_code"
assert_not_contains "waiting: the page is current: the message" "$try_out" "older than the outdated records"
approve
assert_eq "waiting: the approval with the page that was built again" 0 "$approve_code"

# A project that builds no page has no page that can be older.
new_shop no-page
add_ac 3
add_test 3 tests/three.test.sh
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
assert_eq "no page: red is recorded" 0 "$try_code"

finish
