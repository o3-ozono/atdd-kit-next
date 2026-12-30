# Helpers for the tests of lines.sh, the command of the hooks of a run
# through the flow. Source assert.sh first.
lines="$root/plugins/atdd-kit/skills/atdd/scripts/lines.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
cd "$work" || exit 1
# The folder in which lines.sh keeps the lines that wait, and a short wait for
# the text with the line, so that a refusal takes no second.
export ATDD_KIT_LINES_DIR="$work/lines-state"
export ATDD_KIT_LINES_WAIT=0.2

# The command with which the atdd skill reads the flow, and what the script
# prints for the shortest flow.
read_command='bash "/plugin/skills/atdd/scripts/steps.sh"'
short_flow='1. interview
2. atdd
3. commit'
# The line that waits after the shortest flow was read.
short_line='Step 1 of 3: interview. Next: atdd.'

# event <event> <session> <first> [second]: print the JSON object that Claude
# Code passes to a hook, with the current folder as the folder of the session.
#   read <session> <command> <output>    after a Bash call
#   text <session> <text>                a text of the reply
#   part <session> <text>                a part of a text that is not its end
#   tool <session> <tool> <command, name of a skill, or file path>    before a tool call
event() {
  python3 - "$@" <<'PY'
import json, os, sys

kind, session, first = sys.argv[1], sys.argv[2], sys.argv[3]
second = sys.argv[4] if len(sys.argv) > 4 else ""
data = {"session_id": session, "transcript_path": "/nowhere/" + session + ".jsonl", "cwd": os.getcwd()}
if kind == "read":
    data.update(hook_event_name="PostToolUse", tool_name="Bash", tool_input={"command": first},
                tool_response={"stdout": second, "stderr": "", "interrupted": False}, tool_use_id="toolu_1")
elif kind in ("text", "part"):
    data.update(hook_event_name="MessageDisplay", turn_id="turn-1", message_id="message-1", index=0,
                final=kind == "text", delta=first)
else:
    if first == "Bash":
        given = {"command": second}
    elif first == "Skill":
        given = {"skill": second, "args": "a request"}
    else:
        given = {"file_path": second, "content": "x"}
    data.update(hook_event_name="PreToolUse", tool_name=first, tool_input=given, tool_use_id="toolu_2")
print(json.dumps(data))
PY
}

# read_flow <session> [steps] [command]: pass the Bash call that read the flow
# to the hook. Without steps, the script printed the shortest flow.
read_flow() {
  event read "$1" "${3:-$read_command}" "${2:-$short_flow}" | bash "$lines" read
}

# say <session> <text>: pass a text of the reply to the hook.
say() { event text "$1" "$2" | bash "$lines" text; }

# in_atdd <session> [steps]: bring the session into the step `atdd`: it read the
# flow, and texts of its reply showed the step line of each step up to `atdd`.
# Without steps, the flow is the shortest one.
in_atdd() {
  local steps="${2:-$short_flow}" total n=0 step="" next
  read_flow "$1" "$steps"
  total="$(printf '%s\n' "$steps" | grep -c .)"
  while [ "$step" != atdd ] && [ "$n" -lt "$total" ]; do
    n=$((n + 1))
    step="$(printf '%s\n' "$steps" | sed -n "${n}s/^[0-9]*\. //p")"
    next="$(printf '%s\n' "$steps" | sed -n "$((n + 1))s/^[0-9]*\. //p")"
    say "$1" "Step $n of $total: $step. Next: $next."
  done
}

# in_interview <session> [steps]: bring the session into the step `interview`: it
# read the flow, and a text of its reply showed the first step line and no line
# of a later step. Without steps, the flow is the shortest one.
in_interview() {
  local steps="${2:-$short_flow}"
  read_flow "$1" "$steps"
  say "$1" "Step 1 of $(printf '%s\n' "$steps" | grep -c .): interview. Next: $(printf '%s\n' "$steps" | sed -n '2s/^[0-9]*\. //p')."
}

# say_part <session> <text>: pass a part of a text, which more of the text follows.
say_part() { event part "$1" "$2" | bash "$lines" text; }

# call <session> <tool> <command, name of a skill, or file path>: pass a tool
# call to the hook. Sets call_out, what the hook printed, and call_code, its
# exit code.
call() {
  call_out="$(event tool "$1" "$2" "$3" | bash "$lines" tool 2>&1)"
  call_code=$?
}

# decision: "refused" when the hook answered the last call with the decision
# deny for the event PreToolUse, "run" when it printed nothing, and the output
# in every other case. With an exit code other than 0, the code stands first.
decision() {
  [ "$call_code" -eq 0 ] || printf 'exit %s: ' "$call_code"
  if [ -z "$call_out" ]; then
    echo run
    return
  fi
  printf '%s' "$call_out" | python3 -c '
import json, sys
text = sys.stdin.read()
try:
    out = json.loads(text)["hookSpecificOutput"]
    ok = out["hookEventName"] == "PreToolUse" and out["permissionDecision"] == "deny" and out["permissionDecisionReason"]
except (ValueError, KeyError, TypeError):
    ok = False
print("refused" if ok else text)'
}

# reason: the reason of the last refusal.
reason() {
  printf '%s' "$call_out" | python3 -c 'import json, sys; print(json.load(sys.stdin)["hookSpecificOutput"]["permissionDecisionReason"])' 2>/dev/null
}

# assert_refused <name> / assert_run <name>: the decision on the last call.
assert_refused() { assert_eq "$1" refused "$(decision)"; }
assert_run() { assert_eq "$1" run "$(decision)"; }
