# Helpers for the tests of the hooks that see a call of the tool Agent. Source
# assert.sh and helpers/lines.sh first: they give decision, reason, and the
# assertions on the decision.
#
# The commands come from the front matter of the skill, so that a test also
# fails when the skill does not register a hook for the tool Agent.
skill_dir="$root/plugins/atdd-kit/skills/atdd"
settings_file=".atdd-kit/config.yml"

# agent_hooks: the commands that the skill registers before a call of the tool
# Agent, one in each line.
agent_hooks() {
  python3 - "$skill_dir/SKILL.md" <<'PY'
import re, sys

event = matcher = None
with open(sys.argv[1], encoding="utf-8") as f:
    front = f.read().split("\n---\n")[0]
for line in front.split("\n"):
    found = re.fullmatch(r"  (\w+):", line)
    if found:
        event, matcher = found.group(1), None
    found = re.fullmatch(r'    - matcher: "(.*)"', line)
    if found:
        matcher = found.group(1)
    found = re.fullmatch(r"          command: '(.*)'", line)
    if found and event == "PreToolUse" and matcher and re.fullmatch(matcher, "Agent"):
        print(found.group(1))
PY
}

# launch <session> <description> [model=<model>] [type=<type>] [cwd=<folder>]:
# pass a call of the tool Agent to every hook that the skill registers for it.
# Sets call_out, the first output of a hook, and call_code, the last exit code
# that is not 0. Without a description (-), the call has none.
launch() {
  local command one hook_code
  python3 - "$@" > "$work/agent.json" <<'PY'
import json, os, sys

session, description = sys.argv[1], sys.argv[2]
given = {"prompt": "Do the work.", "run_in_background": False}
if description != "-":
    given["description"] = description
folder = os.getcwd()
for part in sys.argv[3:]:
    name, value = part.split("=", 1)
    if name == "cwd":
        folder = value
    else:
        given[{"model": "model", "type": "subagent_type"}[name]] = value
print(json.dumps({
    "session_id": session, "transcript_path": "/nowhere/" + session + ".jsonl", "cwd": folder,
    "hook_event_name": "PreToolUse", "tool_name": "Agent", "tool_input": given, "tool_use_id": "toolu_3",
}))
PY
  call_out=""
  call_code=0
  agent_hooks > "$work/agent-hooks"
  if ! [ -s "$work/agent-hooks" ]; then
    call_out="the skill registers no hook for the tool Agent"
    return
  fi
  while IFS= read -r command; do
    one="$(CLAUDE_PLUGIN_ROOT="$root/plugins/atdd-kit" bash -c "$command" < "$work/agent.json" 2>&1)"
    hook_code=$?
    [ "$hook_code" -eq 0 ] || call_code="$hook_code"
    [ -n "$call_out" ] || call_out="$one"
  done < "$work/agent-hooks"
}

# agent_settings [line]...: write the settings file with these lines. Without an
# argument, remove it.
agent_settings() {
  if [ "$#" -eq 0 ]; then
    rm -f "$settings_file"
    return
  fi
  mkdir -p "$(dirname "$settings_file")"
  printf '%s\n' "$@" > "$settings_file"
}
