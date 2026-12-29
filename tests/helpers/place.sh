# Helpers for the tests of place.sh, the command of the hooks of the atdd skill.
# Source assert.sh, cart.sh, and page.sh first.
place="$root/plugins/atdd-kit/skills/atdd/scripts/place.sh"
# The folder in which place.sh keeps the pages that wait, and a short wait for
# the text with the place, so that a refusal takes no second.
export ATDD_KIT_PLACE_DIR="$work/place-state"
export ATDD_KIT_PLACE_WAIT=0.2

# event <event> <session> <first> [second]: print the JSON object that Claude
# Code passes to a hook, with the current folder as the folder of the session.
#   built <session> <command> <output>    after a Bash call
#   text  <session> <text>                a text of the reply
#   tool  <session> <tool> <file path or command>    before a tool call
event() {
  python3 - "$@" <<'PY'
import json, os, sys

kind, session, first = sys.argv[1], sys.argv[2], sys.argv[3]
second = sys.argv[4] if len(sys.argv) > 4 else ""
data = {"session_id": session, "transcript_path": "/nowhere/" + session + ".jsonl", "cwd": os.getcwd()}
if kind == "built":
    data.update(hook_event_name="PostToolUse", tool_name="Bash", tool_input={"command": first},
                tool_response={"stdout": second, "stderr": "", "interrupted": False}, tool_use_id="toolu_1")
elif kind == "text":
    data.update(hook_event_name="MessageDisplay", turn_id="turn-1", message_id="message-1", index=0, final=True, delta=first)
else:
    given = {"command": second} if first == "Bash" else {"file_path": second, "content": "x"}
    data.update(hook_event_name="PreToolUse", tool_name=first, tool_input=given, tool_use_id="toolu_2")
print(json.dumps(data))
PY
}

# build_page <session>: build the page of the spec file with page.py and pass the
# event of that Bash call to the hook. Sets html_file, the path that page.py printed.
build_page() {
  run_page
  event built "$1" "python3 \"$page\" $spec" "$page_out" | bash "$place" built
}

# say <session> <text>: pass a text of the reply to the hook.
say() { event text "$1" "$2" | bash "$place" text; }

# call <session> <tool> <file path or command>: pass a tool call to the hook.
# Sets call_out, what the hook printed, and call_code, its exit code.
call() {
  call_out="$(event tool "$1" "$2" "$3" | bash "$place" tool 2>&1)"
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
