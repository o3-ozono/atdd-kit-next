# Helpers for the tests that run the setup skill with `claude -p` on a sample
# project. Source assert.sh and live.sh first.
flow="$plugin/skills/setup/scripts/flow.sh"
settings_file=".atdd-kit/config.yml"

# The verdict of a run also depends on this file and on the stand-in for the
# question tool, so add them to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  { live_key_base; cat "$root/tests/helpers/setup.sh" "$root/tests/helpers/ask_server.py"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# setup_sample: create a sample with two skills of its own and enter it. One
# skill writes a document before the implementation, and the other does not
# belong to a flow. Commit the sample with commit_sample after the test has
# added its own files.
setup_sample() {
  new_sample
  mkdir -p .claude/skills/write-requirements .claude/skills/format-code
  cat > .claude/skills/write-requirements/SKILL.md <<'MD'
---
name: write-requirements
description: Writes the requirements document of a request before any code is written. Use it before the implementation of a new feature.
---

# Write the requirements

Ask the user for the problem and the goal of the request, and write them to `docs/requirements.md`.
MD
  cat > .claude/skills/format-code/SKILL.md <<'MD'
---
name: format-code
description: Formats the Python files of the project. Use it when the user asks to format the code.
---

# Format the code

Run `python3 -m black .` in the root folder of the project.
MD
  printf 'def greet(name):\n    return "Hello, " + name\n' > greet.py
}

# decided_flow: write to the sample a settings file that holds a decided flow
# between other lines.
decided_flow() {
  cat > "$settings_file" <<'YML'
spec_language: en
# The flow of the project
flow_before: write-requirements
flow_after: none
flow_issue: none
flow_until: pr
spec_page: none
pbt_library: none
YML
}

# offer_question_tool <answer>...: give the runs from here on a tool for asking
# the user a question. The tool returns the answers in this order, one for each
# question, and writes the arguments of each call as a line to the file $asked.
offer_question_tool() {
  asked="$work/asked"
  : > "$asked"
  printf '%s\n' "$@" > "$work/answers"
  python3 - "$root/tests/helpers/ask_server.py" "$asked" "$work/answers" > "$work/mcp.json" <<'PY'
import json
import sys

server = {"command": "python3", "args": [sys.argv[1]], "env": {"ASK_LOG": sys.argv[2], "ASK_ANSWERS": sys.argv[3]}}
print(json.dumps({"mcpServers": {"ask": server}}))
PY
  question_tool=1
}

# run_setup <arguments of the skill>: the first turn of the setup skill.
run_setup() {
  if [ -n "${question_tool:-}" ]; then
    run_claude "/atdd-kit:setup${1:+ $1}" --mcp-config "$work/mcp.json" --allowedTools mcp__ask__ask_user
  else
    run_claude "/atdd-kit:setup${1:+ $1}"
  fi
}

# setting <key>: the value of the line of a key in the settings file of the sample.
setting() { sed -n "s/^$1:[ ]*//p" "$proj/$settings_file"; }

# show_flow: run `flow.sh show` in the sample. Keep the steps in shown and the
# exit code in shown_code.
show_flow() {
  shown="$(cd "$proj" && bash "$flow" show 2>/dev/null)"
  shown_code=$?
}

# has_steps <label> <text> <steps>: every line of the steps is in the text.
has_steps() {
  local line
  if [ -z "$3" ]; then
    fail "$1: the test has no steps to look for"
    return
  fi
  while IFS= read -r line; do
    assert_contains "$1" "$2" "$line"
  done <<LINES
$3
LINES
}

# written: the files of the sample that the runs created, changed, or removed,
# one in each line, as `git status --porcelain` prints them.
written() { git -C "$proj" status --porcelain --untracked-files=all; }

# marks <text>: the number of question marks in the text.
marks() {
  printf '%s' "$1" | python3 -c 'import sys
t = sys.stdin.read()
print(t.count("?") + t.count("\uff1f"))'
}

# texts: every text that the main agent wrote in the last run.
texts() { awk -F '\t' '$2 == "text" { print $4 }' "$work/steps"; }

# calls_of_set: the number of Bash calls of the last run that run `flow.sh set`.
# A call can keep the path of the script in a variable, so the call counts when
# it names the script and sets one of the four keys.
calls_of_set() {
  awk -F '\t' '$2 == "Bash" && $4 ~ /flow\.sh/ && $4 ~ / set +flow_(before|after|issue|until) / { n++ } END { print n + 0 }' "$work/events"
}

# edits_of_settings: the number of Write and Edit calls of the last run on the
# settings file.
edits_of_settings() {
  awk -F '\t' '($2 == "Write" || $2 == "Edit") && $4 ~ /config\.yml$/ { n++ } END { print n + 0 }' "$work/events"
}

# offered: the names of the skills that the session of the last run offers, one
# in each line, as the first event of the transcript lists them.
offered() {
  python3 - "$transcript" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            item = json.loads(line)
        except ValueError:
            continue
        if isinstance(item, dict) and item.get("type") == "system" and item.get("subtype") == "init":
            names = list(item.get("skills") or []) + list(item.get("slash_commands") or [])
            print("\n".join(sorted(set(names))))
            break
PY
}

# names_of <key>: the names of the skills in the value of a key, one in each line.
names_of() {
  setting "$1" | tr ',' '\n' | sed 's/^[ ]*//; s/[ ]*$//' | grep -v -x -e none -e ''
}
