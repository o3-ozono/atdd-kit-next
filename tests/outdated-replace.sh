#!/usr/bin/env bash
# AC-119-2 of specs/outdated-tests/spec.md: a second outdated record for a file
# takes the place of the first and keeps its number, and the other records keep
# theirs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/outdated.sh"

new_shop replace
outdated rewrite tests/one.test.sh 'the first note'
outdated rewrite tests/two.test.sh 'the second note'
outdated remove tests/total.test.sh 'the third note'

# The action and the note change.
outdated remove tests/one.test.sh 'the fourth note'
assert_eq "AC-119-2: exit code" 0 "$outdated_code"
assert_contains "AC-119-2: the number that the call prints" "$outdated_out" "Recorded outdated-1"
assert_eq "AC-119-2: the records" \
  "outdated-1|not-removed|tests/one.test.sh:|note: the fourth note
outdated-2|not-rewritten|tests/two.test.sh:|note: the second note
outdated-3|not-removed|tests/total.test.sh:|note: the third note" "$(seen)"
rows
assert_not_contains "AC-119-2: the earlier note is gone" "$out" "the first note"

# A record in the middle changes. The same file can be named in another way.
outdated remove "./tests/two.test.sh" 'the fifth note'
assert_contains "AC-119-2: another spelling of the path: the number" "$outdated_out" "Recorded outdated-2"
outdated rewrite "$PWD/tests/total.test.sh" 'the sixth note'
assert_contains "AC-119-2: an absolute path: the number" "$outdated_out" "Recorded outdated-3"
assert_eq "AC-119-2: the records after two more calls" \
  "outdated-1|not-removed|tests/one.test.sh:|note: the fourth note
outdated-2|not-removed|tests/two.test.sh:|note: the fifth note
outdated-3|not-rewritten|tests/total.test.sh:|note: the sixth note" "$(seen)"

finish
