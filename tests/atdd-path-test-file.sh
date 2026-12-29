#!/usr/bin/env bash
# AC-50-2 of specs/completion-check/spec.md: record.sh writes the path of a test
# file that is given as an absolute path into the record as its path relative
# to the current folder.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/paths.sh"

new_cart project
add_ac 1
add_ac 2
add_test 1 tests/one.test.sh
through_link
reset_records

# A test file inside the current folder, by a path that does not start with $PWD.
bash "$record" red "$spec" AC-1 "$real/tests/one.test.sh" -- 'sh tests/one.test.sh' >/dev/null 2>&1
assert_eq "inside: exit code" 0 "$?"
assert_eq "inside: recorded paths" "tests/one.test.sh" "$(recorded_paths)"

# A test file outside the current folder.
mkdir -p "$outside/tests"
add_test 2 "$outside/tests/two.test.sh"
bash "$record" red "$spec" AC-2 "$outside/tests/two.test.sh" -- "sh $outside_rel/tests/two.test.sh" >/dev/null 2>&1
assert_eq "outside: exit code" 0 "$?"
assert_eq "outside: recorded paths" "$outside_rel/tests/two.test.sh tests/one.test.sh" "$(recorded_paths)"

# check.sh finds the recorded files by those paths.
touch impl-1 impl-2
run_check "$spec" --no-all
assert_eq "state of AC-1" "verified" "$(state_of AC-1)"
assert_eq "state of AC-2" "verified" "$(state_of AC-2)"

finish
