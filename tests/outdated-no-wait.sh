#!/usr/bin/env bash
# AC-119-20 of specs/outdated-tests/spec.md: a project that does not wait for the
# approval gets no refusal and no failing row for an outdated record.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

new_shop no-wait
project_goes_on
add_ac 3
add_test 3 tests/three.test.sh
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
outdated remove tests/two.test.sh 'checks step 2, which the task drops'

try red "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
assert_eq "AC-119-20: red: exit code" 0 "$try_code"
try guard "$spec" tests/total.test.sh -- 'sh tests/total.test.sh'
assert_eq "AC-119-20: guard: exit code" 0 "$try_code"
mv impl-1 impl-1.off
try broken "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh'
mv impl-1.off impl-1
assert_eq "AC-119-20: broken: exit code" 0 "$try_code"
touch impl-3
try change "$spec" AC-3 tests/three.test.sh -- 'sh tests/three.test.sh'
assert_eq "AC-119-20: change: exit code" 0 "$try_code"

run_check "$spec" --all 'sh all.sh'
assert_eq "AC-119-20: the first row" "not-rewritten" "$(state_of outdated-1)"
assert_eq "AC-119-20: the second row" "not-removed" "$(state_of outdated-2)"
assert_not_contains "AC-119-20: no row says that a record is not approved" "$out" "not approved"
assert_eq "AC-119-20: exit code of check.sh" 0 "$code"

finish
