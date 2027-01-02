#!/usr/bin/env bash
# AC-119-14 of specs/outdated-tests/spec.md: when the task took a line from a
# test of an earlier task and no outdated record names the file, check.sh prints
# a failing row with the file and answers not complete.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# caught <name> <file>: check.sh names the file in a failing row.
caught() {
  run_check "$spec" --all 'sh all.sh'
  if [ -n "$(unrecorded "$2")" ]; then
    pass
  else
    fail "AC-119-14: $1: no failing row holds '$2' and 'record.sh outdated'"
    printf '%s\n' "$out" | sed 's/^/    | /' >&2
  fi
  assert_eq "AC-119-14: $1: exit code" 1 "$code"
  assert_eq "AC-119-14: $1: the result" "Result: not complete" "$(result)"
}

# restore: take the files of the last commit back.
restore() { git reset -q && git checkout -q -- .; }

new_shop unrecorded
run_check "$spec" --all 'sh all.sh'
assert_eq "no change: exit code" 0 "$code"

rewrite_one
caught "a changed line" tests/one.test.sh
assert_eq "AC-119-14: a changed line: the other test is not named" "" "$(unrecorded tests/two.test.sh)"
restore

printf '# AC-2 shows 2\n' > tests/two.test.sh
caught "a removed line" tests/two.test.sh
restore

printf '[ -f impl-1 ] || exit 1\n# AC-1 shows 1\n' > tests/one.test.sh
caught "lines in another order" tests/one.test.sh
restore

rm tests/one.test.sh
caught "a file that is gone" tests/one.test.sh
restore

git rm -q tests/two.test.sh
caught "a removal that is staged" tests/two.test.sh
restore

# A line was removed and the ID with it.
printf '[ -f impl-1 ] || exit 1\n' > tests/one.test.sh
caught "the line with the ID is gone" tests/one.test.sh
restore

# The task changed two tests. Both are named.
rewrite_one
printf '# AC-2 shows 2\n' > tests/two.test.sh
caught "two files: the first" tests/one.test.sh
caught "two files: the second" tests/two.test.sh

# A record for one of them leaves the other.
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
caught "a record for the other file" tests/two.test.sh
assert_eq "AC-119-14: a record for the other file: the recorded file is not named" "" "$(unrecorded tests/one.test.sh)"
restore

# The ID of an AC that an earlier task recorded and did not commit is an
# earlier ID too.
new_shop kept
add_ac 3
add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch impl-3
git add tests/three.test.sh
git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -q -m "the test of a task whose spec file is not committed"
reset_records
printf '# AC-3 shows 3 with tax\n[ -f impl-3 ] || exit 1\n' > tests/three.test.sh
caught "an AC that is not committed" tests/three.test.sh

# A project that waits gets the same row.
new_shop waits
project_waits
rewrite_one
caught "a project that waits" tests/one.test.sh

finish
