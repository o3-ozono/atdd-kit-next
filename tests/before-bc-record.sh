#!/usr/bin/env bash
# BC-118-1 of specs/failures-before/spec.md, record a test that fails before
# the task, checked with examples. A call of record.sh before adds one before
# record when the working tree holds a change and the command failed in every
# run, and none otherwise. The record holds the command and the reason as the
# call got them, and the full hash of the last commit. The call leaves the
# files of the project, what Git says about it, and the earlier records as
# they were.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# snapshot: the files of the project outside the folder of the records with
# their checksums, and what Git says about the project.
snapshot() {
  find . -type f ! -path './.git/*' ! -path './.atdd-kit/run/*' | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s %s\n' "$(cksum < "$f")" "$f"
  done
  git status --porcelain
  git stash list
  git worktree list
  git rev-parse HEAD
}

records_text() { cat "$proj"/.atdd-kit/run/*.records 2>/dev/null; }

# example <name> <records that the call adds> <argument>...: one call of
# record.sh before in the project as it stands.
example() {
  local name="$1" grow="$2" count kept snap now
  shift 2
  count="$(before_records)"
  kept="$(records_text)"
  snap="$(snapshot)"
  run_before "$@"
  assert_eq "BC-118-1: $name: the before records" "$((count + grow))" "$(before_records)"
  assert_eq "BC-118-1: $name: the files of the project and what Git says" "$snap" "$(snapshot)"
  now="$(records_text)"
  case "$now" in
    "$kept"*) pass ;;
    *) fail "BC-118-1: $name: the call changed or removed an earlier record" ;;
  esac
}

# holds <name> <reason> <command>: the records hold them, and the full hash of
# the last commit.
holds() {
  assert_contains "BC-118-1: $1: the record holds the reason" "$(records_text)" "$2"
  assert_contains "BC-118-1: $1: the record holds the command" "$(records_text)" "$3"
  assert_contains "BC-118-1: $1: the record holds the full hash of the last commit" "$(records_text)" "$(git rev-parse HEAD)"
}

odd_reason='the owner adds "prices.csv"; it costs $5 & more'
odd_command="sh tests/old.test.sh 'two words' \"\$HOME\""

# The command fails in the working tree and in the copy of the last commit.
before_cart recorded
verify_ac 1
git stash list > /dev/null
example "the command fails in every run" 1 "$spec" "$reason" -- "$old"
holds "the command fails in every run" "$reason" "$old"
example "a second record with other characters" 1 "$spec" "$odd_reason" -- "$odd_command"
holds "a second record with other characters" "$odd_reason" "$odd_command"
example "a command that could not run" 0 "$spec" "$reason" -- "no-such-command-of-this-test"

# The command passes in the working tree.
: > fixed-old
example "the command passes in the working tree" 0 "$spec" "$reason" -- "$old"

# The command passes in the copy of the last commit.
new_cart caused
old_test
: > fixed-old
commit_all "before the task"
rm fixed-old
add_ac 1
reset_records
example "the command passes against the last commit" 0 "$spec" "$reason" -- "$old"

# The command fails in the copy of the remote default commit too.
new_cart three-runs
old_test
commit_all "the default branch of origin"
origin_at "$(git rev-parse HEAD)"
printf 'a later commit\n' > notes.txt
commit_all "before the task"
add_ac 1
reset_records
example "the command fails against the remote default commit too" 1 "$spec" "$reason" -- "$old"
holds "the command fails against the remote default commit too" "$reason" "$old"

# The command passes in the copy of the remote default commit.
new_cart fixed-there
old_test
: > fixed-old
commit_all "the default branch of origin"
origin_at "$(git rev-parse HEAD)"
rm fixed-old
commit_all "a commit that the default branch of origin does not hold"
add_ac 1
reset_records
example "the command passes against the remote default commit" 0 "$spec" "$reason" -- "$old"

# The working tree holds no change since the last commit.
new_cart clean
old_test
add_ac 1
commit_all "the task is in the last commit"
reset_records
example "no change since the last commit" 0 "$spec" "$reason" -- "$old"

# The key is the name of a behavior-preserving change.
new_cart named
old_test
commit_all "before the change"
printf 'the change\n' > notes.txt
example "the name of a behavior-preserving change" 1 tidy "$reason" -- "$old"
holds "the name of a behavior-preserving change" "$reason" "$old"

finish
