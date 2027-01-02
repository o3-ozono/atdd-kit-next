#!/usr/bin/env bash
# AC-119-4 of specs/outdated-tests/spec.md: record.sh outdated writes no record
# for a call that is not well-formed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/outdated.sh"

# bad <name> <argument>...: the call exits with 2 and writes no record.
bad() {
  bad_name="$1"
  shift
  bad_out="$(bash "$record" outdated "$@" 2>&1)"
  assert_eq "AC-119-4: $bad_name: exit code" 2 "$?"
  rows
  assert_eq "AC-119-4: $bad_name: the rows of outdated records" "" "$(outdated_rows)"
}

new_shop malformed
bad "another word as the action" "$spec" delete tests/one.test.sh 'a note'
bad "an action in capitals" "$spec" Rewrite tests/one.test.sh 'a note'
bad "an empty action" "$spec" '' tests/one.test.sh 'a note'
bad "no note" "$spec" rewrite tests/one.test.sh
bad "an empty note" "$spec" rewrite tests/one.test.sh ''
bad "a note of spaces" "$spec" rewrite tests/one.test.sh '   '
bad "a note of a tab" "$spec" rewrite tests/one.test.sh "$(printf '\t')"
bad "a note of two lines" "$spec" remove tests/one.test.sh "$(printf 'one\ntwo')"
bad "a fifth argument" "$spec" rewrite tests/one.test.sh 'a note' 'more'
bad "the file before the action" "$spec" tests/one.test.sh rewrite 'a note'
bad "no file and no note" "$spec" rewrite
bad "a spec file alone" "$spec"
bad "no argument"

# The form is what was wrong: the same file is recorded by a call in the form.
outdated rewrite tests/one.test.sh 'a note'
assert_eq "a call in the form: exit code" 0 "$outdated_code"
rows
assert_eq "a call in the form: the rows of outdated records" "outdated-1" "$(outdated_rows)"

finish
