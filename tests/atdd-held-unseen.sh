#!/usr/bin/env bash
# AC-21-4 of specs/completion-check/spec.md: record.sh held records nothing for
# an AC whose test passes before the implementation while record.sh broken
# recorded no run for that AC with the same command and the same test files.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# refused <name>: record.sh held recorded nothing and named record.sh broken.
refused() {
  assert_eq "$1: exit code" 1 "$held_code"
  assert_contains "$1: the message" "$held_out" "record.sh broken"
  assert_contains "$1: nothing was recorded" "$held_out" "Nothing was recorded"
  assert_eq "$1: held records of the AC" 0 "$(held_records 1)"
}

# No run was recorded at all.
new_reworded_unseen none
held 1 tests/one.test.sh
refused none
run_check "$spec" --all 'sh all.sh'
assert_eq "none: state of the AC" "FAIL" "$(state_of AC-1)"

# The recorded run has another command.
new_reworded_unseen command
mv impl-1 impl-1.off
bash "$record" broken "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh && true' >/dev/null 2>&1
mv impl-1.off impl-1
assert_eq "command: broken records of the AC" 1 "$(records_of broken AC-1)"
held 1 tests/one.test.sh
refused command

# A test file changed after the recorded run.
new_reworded_unseen file
see_broken 1 tests/one.test.sh
assert_eq "file: broken records of the AC" 1 "$(records_of broken AC-1)"
printf '# one more line\n' >> tests/one.test.sh
held 1 tests/one.test.sh
refused file

# The recorded run names one more test file.
new_reworded_unseen more
printf '# a helper of the test\n' > tests/helper.sh
mv impl-1 impl-1.off
bash "$record" broken "$spec" AC-1 tests/one.test.sh tests/helper.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
mv impl-1.off impl-1
assert_eq "more: broken records of the AC" 1 "$(records_of broken AC-1)"
held 1 tests/one.test.sh
refused more

# The recorded run belongs to another AC.
new_reworded_unseen other
reword 2
see_broken 2 tests/two.test.sh
assert_eq "other: broken records of the other AC" 1 "$(records_of broken AC-2)"
held 1 tests/one.test.sh
refused other

finish
