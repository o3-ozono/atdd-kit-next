#!/usr/bin/env bash
# AC-32-5 of specs/completion-check/spec.md: record.sh guard records nothing for
# a guard with a test file that is not in the last commit while record.sh broken
# recorded no run for the guards of the spec file with the same command and the
# same test files. It names each test file that is not in the last commit.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# refused <name>: record.sh guard recorded nothing and named record.sh broken.
# It keeps the message, without the lines that repeat the command and its
# output, in msg.
refused() {
  msg="$(printf '%s\n' "$guard_out" | grep '^record\.sh:')"
  assert_eq "$1: exit code" 1 "$guard_code"
  assert_contains "$1: the message" "$guard_out" "record.sh broken"
  assert_contains "$1: nothing was recorded" "$guard_out" "Nothing was recorded"
  assert_eq "$1: guard records" 0 "$(records_of guard -)"
}

# No run was recorded at all, and Git does not track the test file.
new_added none
guard tests/total.test.sh
refused none
assert_contains "none: the test file is named" "$msg" "tests/total.test.sh"
run_check "$spec" --no-all
assert_eq "none: no guard row" "" "$(state_of guard-1)"

# The test file is in the last commit, and a test was added to it.
new_bug changed
touch works-remove
add_guard_test remove tests/total.test.sh
guard tests/total.test.sh
refused changed
assert_contains "changed: the test file is named" "$msg" "tests/total.test.sh"

# The project has no commit.
new_cart no-commit
add_ac 1
reset_records
touch works-total
add_guard_test total tests/total.test.sh
guard tests/total.test.sh
refused no-commit

# Of two test files, the message names the one that is not in the last commit.
new_bug two-files
touch works-remove
add_guard_test remove tests/remove.test.sh
guard_out="$(bash "$record" guard "$spec" tests/total.test.sh tests/remove.test.sh -- 'sh tests/total.test.sh && sh tests/remove.test.sh' 2>&1)"
guard_code=$?
refused two-files
assert_contains "two files: the added test file is named" "$msg" "tests/remove.test.sh"
assert_not_contains "two files: the test file of the last commit is not named" "$msg" "tests/total.test.sh"

# Two test files are not in the last commit, and the message names both.
new_added both
touch works-remove
add_guard_test remove tests/remove.test.sh
guard_out="$(bash "$record" guard "$spec" tests/total.test.sh tests/remove.test.sh -- 'sh tests/total.test.sh && sh tests/remove.test.sh' 2>&1)"
guard_code=$?
refused both
assert_contains "both: the first test file is named" "$msg" "tests/total.test.sh"
assert_contains "both: the second test file is named" "$msg" "tests/remove.test.sh"

# The recorded run has another command.
new_added command
see_guard_broken total tests/total.test.sh 'sh tests/total.test.sh && true'
assert_eq "command: broken records of the guards" 1 "$(records_of broken guard)"
guard tests/total.test.sh
refused command

# A test file changed after the recorded run.
new_added file
see_guard_broken total tests/total.test.sh
assert_eq "file: broken records of the guards" 1 "$(records_of broken guard)"
printf '# one more line\n' >> tests/total.test.sh
guard tests/total.test.sh
refused file

# The recorded run names one more test file.
new_added more
printf '# a helper of the test\n' > tests/helper.sh
mv works-total works-total.off
bash "$record" broken "$spec" guard tests/total.test.sh tests/helper.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
mv works-total.off works-total
assert_eq "more: broken records of the guards" 1 "$(records_of broken guard)"
guard tests/total.test.sh
refused more

# The recorded run belongs to an AC, not to the guards.
new_added other
add_ac 2
printf '# AC-2 is named here\n' >> tests/total.test.sh
mv works-total works-total.off
bash "$record" broken "$spec" AC-2 tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
mv works-total.off works-total
assert_eq "other: broken records of the AC" 1 "$(records_of broken AC-2)"
guard tests/total.test.sh
refused other

# The recorded run belongs to the guards of another spec file.
new_added other-spec
mkdir -p specs/list
printf '# List\n\n## Acceptance criteria\n' > specs/list/spec.md
mv works-total works-total.off
bash "$record" broken specs/list/spec.md guard tests/total.test.sh -- 'sh tests/total.test.sh' >/dev/null 2>&1
mv works-total.off works-total
assert_eq "other spec: broken records of the guards" 1 "$(records_of broken guard)"
guard tests/total.test.sh
refused other-spec

# The command passes before the fix, and the conditions that come first keep
# their messages: a failing command, and a fix that is in place already.
new_added failing
rm works-total
guard tests/total.test.sh
assert_eq "failing: exit code" 1 "$guard_code"
assert_contains "failing: the message" "$guard_out" "fail before the change"
new_added late
touch impl-1
guard tests/total.test.sh
assert_eq "late: exit code" 1 "$guard_code"
assert_contains "late: the message" "$guard_out" "before the fix"

finish
