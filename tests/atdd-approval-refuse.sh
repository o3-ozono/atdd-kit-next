#!/usr/bin/env bash
# AC-114-7 of specs/spec-approval/spec.md: while an AC or a BC of the spec file is
# unapproved, record.sh records no test for the spec file, exits with 1, and
# prints the command that records the approval.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"

# try_all <name>: every recording call for the spec file is refused.
try_all() {
  records_before="$(all_records)"
  for kind in red held broken change; do
    try "$kind" "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
    assert_open "$1: $kind"
  done
  try broken "$spec" guard tests/total.test.sh -- 'sh tests/total.test.sh'
  assert_open "$1: broken for a guard"
  try guard "$spec" tests/total.test.sh -- 'sh tests/total.test.sh'
  assert_open "$1: guard"
}

new_cart refuse
touch works-total
add_guard_test total tests/total.test.sh
commit_all "before the task"
add_ac 1
add_test 1 tests/one.test.sh
project_waits
reset_records
try_all "nothing is approved"

# Every setting but spec_approval: none waits.
rm .atdd-kit/config.yml
try_all "no settings file"
for value in user yes None ''; do
  project_waits "spec_approval: $value"
  try_all "spec_approval: '$value'"
done
project_waits '# spec_approval: none'
try_all "the line is a comment"

# A guard with a name belongs to no spec file, so it needs no approval.
try guard rename tests/total.test.sh -- 'sh tests/total.test.sh'
assert_eq "a guard with a name: exit code" 0 "$try_code"

# After the approval, each difference makes the spec file open again.
project_waits
approve
add_ac 2
try_all "an AC was added"
approve
drop_ac 2
try_all "an AC was removed"
approve
reword 1
try_all "an AC was changed"
approve
add_id BC-1 1
try_all "a BC was added"

finish
