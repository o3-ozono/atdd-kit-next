#!/usr/bin/env bash
# AC-89-2 of specs/flow/spec.md: while the next step line waits, the hook
# refuses a held call with a reason that holds the line, and no other call.
# After the step line of `atdd`, a held call does the work of the step after
# `atdd`: the atdd skill makes many calls of its own in that step. After the
# first step line, a held call does the work of a later step.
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

# After the first step line: each call that does the work of a later step.
long_flow='1. interview
2. issue
3. skill write-design
4. atdd
5. skill review-tools:review-code
6. commit
7. pr
8. merge
9. release'
for command in \
  'git commit -q -m "feat: a change"' \
  'git switch main && git merge --no-ff work/fix-typo -m "merge the fix" && git push origin main' \
  'git -C /project merge work/fix-typo' \
  'git push -u origin work/fix-typo' \
  'cd /project; git -c user.name=test push' \
  'gh issue create --title "A bug" --body-file body.md' \
  'gh pr create --fill' \
  'GH_REPO=owner/project gh pr merge 12 --squash' \
  'git tag v1.2.0 && gh release create v1.2.0'; do
  in_interview s5 "$long_flow"
  call s5 Bash "$command"
  assert_refused "AC-89-2: in the step interview: $command"
  assert_contains "AC-89-2: the reason in the step interview for: $command" "$(reason)" "Step 2 of 9: issue. Next: skill write-design."
  say s5 "Flow: complete"
done
for skill in "atdd-kit:atdd" "write-design" "review-tools:review-code"; do
  in_interview s5 "$long_flow"
  call s5 Skill "$skill"
  assert_refused "AC-89-2: in the step interview: the skill $skill"
  say s5 "Flow: complete"
done

# After the first step line: the calls of the step interview.
in_interview s5 "$long_flow"
for command in \
  "git fetch; git status -sb; git branch -avv; git log --all --graph --oneline; cat README.md" \
  "git show 58e4d5c" \
  "git log --merges --grep merge" \
  "git merge-base main work/fix-typo" \
  "git stash list" \
  "git switch -c work/fix-typo" \
  "gh pr list --state merged" \
  "gh pr view 12 --json state" \
  "gh issue view 12" \
  "gh release list" \
  'echo "Next I run git merge and gh pr create."' \
  'cat > notes.md <<NOTES
git push
gh pr merge 12
NOTES' \
  "$read_command"; do
  call s5 Bash "$command"
  assert_run "AC-89-2: in the step interview: $command"
done
call s5 Skill "atdd-kit:setup"
assert_run "AC-89-2: in the step interview: a skill that is no step of the flow"
call s5 Skill "review-code"
assert_run "AC-89-2: in the step interview: a skill with a part of the name of a step"
call s5 Write "$PWD/docs/issues/12/tasks.md"
assert_run "AC-89-2: in the step interview: a Write call"
call s5 Edit "$PWD/docs/issues/12/tasks.md"
assert_run "AC-89-2: in the step interview: an Edit call"
# The line still waits after them.
call s5 Bash "git merge work/fix-typo"
assert_refused "AC-89-2: in the step interview: a merge after the other calls"

finish
