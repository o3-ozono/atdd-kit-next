# Helpers for the tests of the hook that refuses to record an approval before
# the user has answered. Source assert.sh, cart.sh, page.sh, and place.sh first.

# pause: let the clock of the files go on, so that two steps have two times.
pause() { sleep 0.05; }

# prompt <session> <text>: pass a prompt to the hook, as Claude Code does when a
# turn starts. Sets prompt_out and prompt_code.
prompt() {
  pause
  prompt_out="$(python3 - "$1" "$2" <<'PY' | bash "$place" said 2>&1
import json, os, sys
session, text = sys.argv[1:]
print(json.dumps({"session_id": session, "transcript_path": "/nowhere/" + session + ".jsonl",
                  "cwd": os.getcwd(), "hook_event_name": "UserPromptSubmit", "prompt": text}))
PY
)"
  prompt_code=$?
  assert_eq "the hook for a prompt: exit code" 0 "$prompt_code"
  # Claude Code adds what this hook prints to the context of the agent.
  assert_eq "the hook for a prompt: output" "" "$prompt_out"
  pause
}

# first_bash <session>: a Bash call of the session ended.
first_bash() {
  pause
  event built "$1" "ls" "specs" | bash "$place" built
  pause
}

# approving <session> [command]: pass an approving call to the hook.
approving() { call "$1" Bash "${2:-bash \"$record\" approve $spec}"; }

# write_spec: write the spec file again, with one more line in its first section.
write_spec() {
  pause
  printf '\nLayer: unit\n' >> "$spec"
  pause
}
