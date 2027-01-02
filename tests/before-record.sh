#!/usr/bin/env bash
# AC-118-1 of specs/failures-before/spec.md: record.sh before records a test
# whose command fails in the working tree, in a copy of the last commit, and,
# when the project has a remote default commit, in a copy of that commit. It
# prints the exit code and the last 20 lines of each run.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# seen <name> <runs>: the last call recorded the old test after that many runs.
seen() {
  assert_eq "AC-118-1: $1: exit code" 0 "$code"
  assert_eq "AC-118-1: $1: the runs of the command" "$2" "$(old_runs)"
  assert_eq "AC-118-1: $1: the lines with the exit code of a run" "$2" "$(exit_lines "$out" 3)"
  assert_eq "AC-118-1: $1: the last line of each run" "$2" "$(lines_with "$out" "old line 25")"
  assert_eq "AC-118-1: $1: the 20th line from the end of each run" "$2" "$(lines_with "$out" "old line 6")"
  assert_eq "AC-118-1: $1: the 21st line from the end of a run" 0 "$(lines_with "$out" "old line 5")"
}

# Without a remote default commit, the command runs two times.
before_cart two-runs
record_old
seen "no remote default commit" 2
has_line "AC-118-1: no remote default commit: the line of the record" "$out" "Recorded before-1"
assert_eq "AC-118-1: no remote default commit: the before records" 1 "$(before_records)"

# The next record of the key gets the next number.
forget_runs
run_before "$spec" "another reason" -- "$old"
seen "a second record" 2
has_line "AC-118-1: a second record: the line of the record" "$out" "Recorded before-2"
assert_eq "AC-118-1: a second record: the before records" 2 "$(before_records)"

# With a remote default commit in which the command fails too, it runs three times.
new_cart three-runs
old_test
commit_all "the default branch of origin"
origin_at "$(git rev-parse HEAD)"
printf 'a later commit\n' > notes.txt
commit_all "before the task"
add_ac 1
reset_records
forget_runs
record_old
seen "a remote default commit" 3
has_line "AC-118-1: a remote default commit: the line of the record" "$out" "Recorded before-1"
assert_eq "AC-118-1: a remote default commit: the before records" 1 "$(before_records)"

# The ref of the remote names the last commit: the project has no remote
# default commit, and the command runs two times.
before_cart same-commit
origin_at "$(git rev-parse HEAD)"
record_old
seen "the ref names the last commit" 2
assert_eq "AC-118-1: the ref names the last commit: the before records" 1 "$(before_records)"

# The project root is a folder of a bigger repository. The command runs in the
# folder of the copy that corresponds to the project root.
new_cart mono/app
old_test
(
  cd .. && git init -q . && git add -A \
    && git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -q -m "before the task"
)
add_ac 1
reset_records
forget_runs
record_old
seen "a project in a folder of the repository" 2
assert_eq "AC-118-1: a project in a folder of the repository: the before records" 1 "$(before_records)"

finish
