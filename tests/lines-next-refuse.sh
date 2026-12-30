#!/usr/bin/env bash
# AC-89-2 of specs/flow/spec.md: while the next step line waits, which is the
# step line of the step after `atdd`, the hook refuses a call that does the work
# of that step, with a reason that holds the line. It does not refuse another
# call, because the atdd skill makes many calls in the step `atdd`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# The step after `atdd` is `commit`, the last step.
in_atdd s1
for command in \
  'git commit -q -m "feat: a change"' \
  'git add receipt.py tests && git commit -q -m "feat: a change" && git log --oneline -2' \
  'cd /project; git commit -am change' \
  'git -C /project -c user.name=test --no-pager commit -m change' \
  'GIT_EDITOR=true git commit --amend' \
  'git add -A
git commit -F - <<MSG
feat: a change
MSG'; do
  # Each command gets a wait of its own, so that no refusal falls into a third
  # round, in which the hook gives way (AC-89-5).
  say s1 "Flow: complete"
  in_atdd s1
  call s1 Bash "$command"
  assert_refused "AC-89-2: a command that commits: $command"
  assert_contains "AC-89-2: the reason for: $command" "$(reason)" "Step 3 of 3: commit. This is the last step."
done
assert_contains "AC-89-2: the reason says what to do after the line" "$(reason)" "make this call again"

# Calls of the atdd skill, and calls that only name a commit.
for command in \
  "python3 -m unittest" \
  "git status --short && git diff" \
  "git add receipt.py" \
  "git log --grep commit" \
  "git show HEAD^{commit}" \
  "git commit-tree HEAD^{tree}" \
  'echo "Next I run git commit."' \
  'cat > tests/test.sh <<'"'EOF'"'
git init -q .
git commit -q -m init
EOF
bash tests/test.sh' \
  'cat > notes.md <<-NOTES
	git commit
	NOTES' \
  'bash "/plugin/skills/atdd/scripts/check.sh" specs/receipt/spec.md --all "python3 -m unittest"'; do
  call s1 Bash "$command"
  assert_run "AC-89-2: a command that does not commit: $command"
done
call s1 Skill "atdd-kit:atdd"
assert_run "AC-89-2: a Skill call while the next step is commit"
call s1 Write "$PWD/receipt.py"
assert_run "AC-89-2: a Write call"
call s1 Edit "$PWD/receipt.py"
assert_run "AC-89-2: an Edit call"
# The wait can be over here (AC-89-5), so start a new one, and make two other calls in it.
say s1 "Flow: complete"
in_atdd s1
call s1 Bash "python3 -m unittest"
assert_run "AC-89-2: another call at the start of a new wait"
call s1 Write "$PWD/receipt.py"
assert_run "AC-89-2: a Write call at the start of a new wait"
# The line still waits after them.
call s1 Bash "git commit -m change"
assert_refused "AC-89-2: a command that commits after the other calls"

# A here-document ends before a command that commits.
say s1 "Flow: complete"
in_atdd s1
call s1 Bash 'cat > notes.md <<EOF
A note
EOF
git commit -am change'
assert_refused "AC-89-2: a command that commits after a here-document"

# The step after `atdd` is `commit`, and more steps follow it.
in_atdd s2 '1. interview
2. issue
3. atdd
4. commit
5. pr
6. merge'
call s2 Bash "git commit -m change"
assert_refused "AC-89-2: a flow that ends with merge"
assert_contains "AC-89-2: the line of a step that is not the last one" "$(reason)" "Step 4 of 6: commit. Next: pr."

# The step after `atdd` calls a skill.
in_atdd s3 '1. interview
2. skill write-design
3. atdd
4. skill review-tools:review-code
5. commit'
call s3 Skill "review-tools:review-code"
assert_refused "AC-89-2: the skill of the next step"
assert_contains "AC-89-2: the line of a step that calls a skill" "$(reason)" "Step 4 of 5: skill review-tools:review-code. Next: commit."
call s3 Skill "review-code"
assert_run "AC-89-2: a skill of another name"
call s3 Skill "atdd-kit:atdd"
assert_run "AC-89-2: the atdd skill"
call s3 Bash "git commit -m change"
assert_run "AC-89-2: a command that commits while the next step calls a skill"

# The step `atdd` of the second task of a split request.
say s1 "Step 3 of 3: commit. This is the last step."
call s1 Bash "git commit -m change"
assert_run "AC-89-2: the commit of the first task after its line"
say s1 "Task 2 of 2: Add the usage page

Step 2 of 3: atdd. Next: commit."
call s1 Bash "git commit -m change"
assert_refused "AC-89-2: the commit of the second task before its line"

# The flow was read again in the session and holds other steps now.
in_atdd s4
read_flow s4 '1. interview
2. atdd
3. commit
4. pr'
say s4 "Step 2 of 4: atdd. Next: commit."
call s4 Bash "git commit -m change"
assert_refused "AC-89-2: after the flow was read again"
assert_contains "AC-89-2: the line of the flow that was read last" "$(reason)" "Step 3 of 4: commit. Next: pr."

finish
