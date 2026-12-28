#!/usr/bin/env bash
# AC-12 of specs/completion-check/spec.md: record.sh held records the test of an
# AC whose text changed in the task and whose test passes before the
# implementation, after record.sh broken recorded a run for that AC with the
# same command and the same test files.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_reworded_unseen record
see_broken 1 tests/one.test.sh
assert_eq "record: exit code of record.sh broken" 0 "$broken_code"
held 1 tests/one.test.sh
assert_eq "record: exit code" 0 "$held_code"
assert_contains "record: message" "$held_out" "Recorded AC-1 as held"
assert_eq "record: held records of the AC" 1 "$(held_records 1)"

# Without reset, the last commit tells what stood before the task.
new_cart no-reset
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
commit_all "first task"
reword 1
see_broken 1 tests/one.test.sh
assert_eq "no reset: exit code of record.sh broken" 0 "$broken_code"
held 1 tests/one.test.sh
assert_eq "no reset: exit code" 0 "$held_code"
assert_eq "no reset: held records of the AC" 1 "$(held_records 1)"

# The order of the test files does not count.
new_reworded_unseen order
printf '# a helper of the test\n' > tests/helper.sh
mv impl-1 impl-1.off
bash "$record" broken "$spec" AC-1 tests/one.test.sh tests/helper.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
assert_eq "order: exit code of record.sh broken" 0 "$?"
mv impl-1.off impl-1
bash "$record" held "$spec" AC-1 tests/helper.sh tests/one.test.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
assert_eq "order: exit code" 0 "$?"
assert_eq "order: held records of the AC" 1 "$(held_records 1)"

finish
