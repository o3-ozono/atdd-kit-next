#!/usr/bin/env bash
# AC-87-12 and AC-87-13 of specs/flow/spec.md: while the first step line waits
# in the session, the hook refuses a call of Bash, Skill, Write, or Edit that
# does not read the flow, with a reason that holds the line that waits. It does
# not refuse a call that reads the flow.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# The shortest flow. Each refused call gets a wait of its own, which read_flow
# starts: the hook gives way after two rounds of refusals, and in a slow run the
# refusals of one wait would fall into more rounds.
read_flow s1
call s1 Bash "git status"
assert_refused "AC-87-12: a Bash call that does not read the flow"
assert_contains "AC-87-12: the reason of the refusal" "$(reason)" "$short_line"
read_flow s1
call s1 Skill "atdd-kit:atdd"
assert_refused "AC-87-12: a Skill call"
assert_contains "AC-87-12: the reason for the Skill call" "$(reason)" "$short_line"
read_flow s1
call s1 Write "$PWD/README.md"
assert_refused "AC-87-12: a Write call"
assert_contains "AC-87-12: the reason for the Write call" "$(reason)" "$short_line"
read_flow s1
call s1 Edit "$PWD/README.md"
assert_refused "AC-87-12: an Edit call"
assert_contains "AC-87-12: the reason for the Edit call" "$(reason)" "$short_line"

# AC-87-13: the calls that read the flow.
read_flow s1
call s1 Bash 'bash "/plugin/skills/flow/scripts/steps.sh"'
assert_run "AC-87-13: a Bash call of steps.sh"
call s1 Bash 'bash "/plugin/skills/setup/scripts/flow.sh" show; echo "exit $?"'
assert_run "AC-87-13: a Bash call of flow.sh"
call s1 Bash 'bash /plugin/skills/setup/scripts/flow.sh set flow_until merge'
assert_run "AC-87-13: a Bash call that saves a key with flow.sh"
# The line still waits after them.
call s1 Bash "git log --oneline"
assert_refused "AC-87-12: a Bash call after the calls that read the flow"

# A flow whose second step calls a skill, with every kind of step.
read_flow s2 '1. interview
2. skill atdd-kit-upstream:prd
3. skill atdd-kit-upstream:design-doc
4. atdd
5. skill review-code
6. commit
7. pr
8. merge
9. release'
call s2 Bash "git fetch"
assert_refused "AC-87-12: a flow of nine steps"
assert_contains "AC-87-12: the number of steps and the second step in the reason" "$(reason)" \
  "Step 1 of 9: interview. Next: skill atdd-kit-upstream:prd."

# A flow with the step `issue`, read with a command that runs more than the script.
read_flow s3 'The flow:
1. interview
2. issue
3. atdd
4. commit
5. pr
exit 0
origin	/tmp/origin.git (fetch)' 'echo "The flow:"; bash "/plugin/skills/flow/scripts/steps.sh"; echo "exit $?"; git remote -v'
call s3 Bash "git branch -avv"
assert_refused "AC-87-12: the output holds more than the steps"
assert_contains "AC-87-12: the steps are the numbered lines from 1. interview on" "$(reason)" \
  "Step 1 of 5: interview. Next: issue."

# The reason tells the agent to make the call again.
assert_contains "AC-87-12: the reason says what to do after the line" "$(reason)" "make this call again"

finish
