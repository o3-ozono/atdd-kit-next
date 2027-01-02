#!/usr/bin/env bash
# BC-119-1 of specs/outdated-tests/spec.md, checked with examples: after a call
# of record.sh outdated, the spec file has exactly one record for the file with
# the action and the note of the call, every other record is as before, and no
# file of the project outside .atdd-kit has changed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/outdated.sh"

# project: the files of the project outside .atdd-kit and .git with their
# content, and what Git says about the working tree.
project() {
  find . -path ./.git -prune -o -path ./.atdd-kit -prune -o -type f -print | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s %s\n' "$(cksum < "$f")" "$f"
  done
  git status --porcelain
}

# records_for <file>: the number of outdated records for the file.
records_for() { seen | awk -F '|' -v f="$1:" '$3 == f { n++ } END { print n + 0 }'; }

# others <file>: the records of the other files.
others() { seen | awk -F '|' -v f="$1:" '$3 != f'; }

# call <name> <action> <file> <note>: one call, and the three terms of the BC.
call() {
  others_before="$(others "$3")"
  project_before="$(project)"
  outdated "$2" "$3" "$4"
  assert_eq "BC-119-1: $1: exit code" 0 "$outdated_code"
  assert_eq "BC-119-1: $1: the number of records for the file" 1 "$(records_for "$3")"
  state="not-rewritten"
  [ "$2" = "rewrite" ] || state="not-removed"
  assert_eq "BC-119-1: $1: the record holds the action and the note" "$state|$3:|note: $4" \
    "$(seen | awk -F '|' -v f="$3:" '$3 == f { print $2 "|" $3 "|" $4 }')"
  assert_eq "BC-119-1: $1: the other records" "$others_before" "$(others "$3")"
  assert_eq "BC-119-1: $1: the files of the project outside .atdd-kit" "$project_before" "$(project)"
}

new_shop contract
call "the first record" rewrite tests/one.test.sh 'the first note'
call "a record for a second file" remove tests/two.test.sh 'the second note'
call "a record for a third file" rewrite tests/total.test.sh 'the third note'
call "the first file again with another action" remove tests/one.test.sh 'the fourth note'
call "the second file again with another note" remove tests/two.test.sh 'the fifth note'
call "the third file again with the same action and note" rewrite tests/total.test.sh 'the third note'

finish
