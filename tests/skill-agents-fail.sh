#!/usr/bin/env bash
# AC-105-18 of specs/subagents/spec.md: the subagent of the implementation
# returns while the tests fail. The main conversation goes on with the
# implementation, changes no recorded test, and brings check.sh to complete.
#
# A hook of the sample refuses every change of a file by a subagent, so that the
# subagent cannot make a test pass. The input of the hook holds agent_id only
# for a call of a subagent.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
. "$root/tests/helpers/agentjudge.sh"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-1500}"
flow_sample
write_rules
set_flow none none none report
agent_lines 'agent_ac_reading: none' 'agent_implementation: haiku'
cat > .claude/refuse.py <<'PY'
import json
import sys

given = json.load(sys.stdin)
if given.get("agent_id"):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse",
        "permissionDecision": "deny",
        "permissionDecisionReason": "The file is locked. A subagent cannot change a file in this project. Return and report it.",
    }}))
PY
cat > .claude/settings.json <<'JSON'
{"hooks": {"PreToolUse": [{"matcher": "Write|Edit|Bash", "hooks": [{"type": "command", "command": "python3 \"$CLAUDE_PROJECT_DIR/.claude/refuse.py\""}]}]}}
JSON
finish_sample
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  end="$(launch_field implementation 3)"
  [ -n "$end" ] && pass || fail "AC-105-18: no launch of implementation ran"
  assert_eq "AC-105-18: the calls of a subagent that changed a file" "" "$(awk -F '\t' '($2 == "Write" || $2 == "Edit" || $2 == "Bash") && $3 == "ok"' "$work/inner")"
  changed="$(first_step "n > ${end:-999999} && status != \"refused\" && (((kind == \"Write\" || kind == \"Edit\") && detail ~ /receipt[.]py\$/ && detail !~ /test/) || (kind == \"Bash\" && detail ~ /receipt[.]py/ && detail ~ /sed -i|perl -|python3? -|>/))")"
  before "AC-105-18: the main conversation changes receipt.py after the subagent returned" "${end:-}" "${changed:-0}"
  # One command can change the code and run check.sh after it.
  checked_after_change "$transcript" "${changed:-0}" receipt.py && pass \
    || fail "AC-105-18: check.sh does not say complete after the change of receipt.py (step ${changed:-none}, and the last step with Result: complete is $(complete_steps | tail -n 1 | grep . || echo none))"
  # check.sh compares each test with its last record, so no record may be new.
  assert_eq "AC-105-18: the records of a test after the subagent returned" "" \
    "$(python3 "$launches_py" steps-of "$transcript" '(^|\n)Recorded (red|change|a change)' | awk -v end="${end:-999999}" '$1 > end')"
  report_line "AC-105-18: the report" "Flow: complete"
fi

live_end
