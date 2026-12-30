#!/usr/bin/env bash
# AC-87-17 of specs/flow/spec.md: while neither the first step line nor the next
# step line waits in the session, the hook does not refuse a tool call, also
# when one of the two lines waits in another session.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# free <name>: no call of the session s1 is refused.
free() {
  call s1 Bash "git status"
  assert_run "AC-87-17: $1: Bash"
  call s1 Skill "atdd-kit:setup"
  assert_run "AC-87-17: $1: Skill"
  call s1 Write "$PWD/README.md"
  assert_run "AC-87-17: $1: Write"
  call s1 Edit "$PWD/README.md"
  assert_run "AC-87-17: $1: Edit"
}

# No command of the session read the flow.
free "the flow was not read"
say s1 "A text before the flow is read."
free "after a text"

# These Bash calls start no wait.
# The flow is not decided: steps.sh printed no step.
event read s1 "$read_command" "" | bash "$lines" read
free "steps.sh printed nothing"
python3 - "$read_command" <<'PY' | bash "$lines" read
import json, os, sys
print(json.dumps({"session_id": "s1", "cwd": os.getcwd(), "hook_event_name": "PostToolUse", "tool_name": "Bash",
                  "tool_input": {"command": sys.argv[1]},
                  "tool_response": {"stdout": "", "stderr": "flow.sh: missing: flow_until\nflow.sh: the flow is not decided. The setup skill decides it.", "interrupted": False}}))
PY
free "steps.sh wrote only to the standard error"
# The setup skill reads and proposes a flow with flow.sh.
read_flow s1 "$short_flow" 'bash "/plugin/skills/setup/scripts/flow.sh" show'
free "flow.sh show printed the steps"
read_flow s1 "$short_flow" 'bash "/plugin/skills/setup/scripts/flow.sh" steps none none none commit'
free "flow.sh steps printed the steps"
# Another command printed the same lines.
read_flow s1 "$short_flow" 'cat notes.txt'
free "another command printed the lines"
# The output of steps.sh holds no line 1. interview.
read_flow s1 '2. atdd
3. commit'
free "the output holds no first step"
read_flow s1 'The first step is 1. interview, then 2. atdd.'
free "the output holds the words inside a line"

# The line waits in another session.
read_flow s2
call s2 Bash "git status"
assert_refused "the session that read the flow"
free "the line waits in another session"
# A text of this session does not end the wait of the other session.
say s1 "$short_line"
call s2 Bash "git status"
assert_refused "the other session after a text of this session"
# The text of the other session ends its own wait only.
say s2 "$short_line"
call s2 Bash "git status"
assert_run "the other session after its own text"
free "after the other session ended its wait"

# The next step line waits in another session, and not in this one.
commit='git add -A && git commit -q -m "feat: a change"'
in_atdd s3
call s3 Bash "$commit"
assert_refused "the session in the step atdd"
call s1 Bash "$commit"
assert_run "AC-87-17: the next step line waits in another session: a command that commits"
free "the next step line waits in another session"
# This session is past the first step line and not yet in the step atdd.
read_flow s4 '1. interview
2. issue
3. atdd
4. commit'
say s4 "Step 1 of 4: interview. Next: issue."
call s4 Bash "$commit"
assert_run "AC-87-17: a command that commits in the step interview"
say s4 "Step 2 of 4: issue. Next: atdd."
call s4 Bash "$commit"
assert_run "AC-87-17: a command that commits in the step issue"
# An earlier run did the step atdd, so no line of a next step is due.
say s4 "Step 3 of 4: atdd. Done in an earlier run."
call s4 Bash "$commit"
assert_run "AC-87-17: a command that commits after the earlier-run line of atdd"

finish
