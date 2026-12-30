#!/usr/bin/env bash
# AC-99-11 of specs/flow/spec.md: after the first step line and before the next
# one, the hook refuses a Bash call whose command creates a branch, with a
# reason that holds the next step line and the form of a task line. A task that
# changes only documents runs no script of the step `atdd`, so the new branch is
# the first call that shows that its work starts.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

for command in \
  'git switch -c work/fix-typo' \
  'git fetch -q; git switch -c work/fix-typo main && printf "text\n" > docs/usage.md' \
  'git switch --create work/fix-typo origin/main' \
  'git switch -C work/fix-typo' \
  'git -C /project switch -q -c work/fix-typo' \
  'git checkout -b work/fix-typo' \
  'cd /project && git checkout -q -B work/fix-typo main'; do
  in_interview s1
  call s1 Bash "$command"
  assert_refused "AC-99-11: $command"
  assert_contains "AC-99-11: the step line in the reason for: $command" "$(reason)" "Step 2 of 3: atdd. Next: commit."
  assert_contains "AC-99-11: the task line in the reason for: $command" "$(reason)" "Task <n> of <total>: "
  say s1 "Flow: complete"
done

# A flow that ends with `atdd` has no commit, so the branch is the only sign.
in_interview s2 '1. interview
2. atdd'
call s2 Bash 'git switch -c work/fix-typo'
assert_refused "AC-99-11: a flow that ends with atdd"
assert_contains "AC-99-11: the reason in a flow that ends with atdd" "$(reason)" "Step 2 of 2: atdd. This is the last step."

# In the step `atdd`, the branch can be created.
say s2 "Step 2 of 2: atdd. This is the last step."
call s2 Bash 'git switch -c work/fix-typo'
assert_run "AC-99-11: after the step line of atdd"

# Calls that create no branch run in the step `interview`.
in_interview s3
for command in \
  'git switch main' \
  'git switch work/fix-typo && git log --oneline -3' \
  'git checkout main -- README.md' \
  'git branch -avv' \
  'git log --oneline -c' \
  'echo "Next I run git switch -c work/fix-typo."'; do
  call s3 Bash "$command"
  assert_run "AC-99-11: $command"
done

finish
