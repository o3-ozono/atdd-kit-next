# Helpers for the tests that decide, show, or change the flow with the atdd
# skill, run with `claude -p` on a sample project. Source assert.sh and live.sh first.
flow="$plugin/skills/atdd/scripts/flow.sh"
settings_file=".atdd-kit/config.yml"

# The verdict of a run also depends on this file, so add it to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  { live_key_base; cat "$root/tests/helpers/setup.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# setup_sample: create a sample with two skills of its own and enter it. One
# skill writes a document before the implementation, and the other does not
# belong to a flow. Commit the sample with commit_sample after the test has
# added its own files.
setup_sample() {
  new_sample
  # The flow is not decided until the test saves one.
  printf 'spec_language: en\nspec_page: none\npbt_library: none\n' > "$settings_file"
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

# run_setup [request]: the first turn of the atdd skill with a request about the
# flow. Without one, the request is to set up the flow.
run_setup() { run_claude "/atdd-kit:atdd ${1:-Set up the flow of this project.}"; }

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

# has_steps_block <label> <text> <steps>: a code block of the text holds the
# lines of the steps, and nothing else.
has_steps_block() {
  if [ -n "$3" ] && printf '%s' "$2" | STEPS="$3" python3 -c '
import os, re, sys
text = sys.stdin.read()
blocks = re.findall(r"^[ ]*```[^\n]*\n(.*?)\n[ ]*```[ ]*$", text, re.DOTALL | re.MULTILINE)
sys.exit(0 if os.environ["STEPS"] in blocks else 1)'; then
    pass
  else
    fail "$1: no code block holds exactly the steps"
    printf '%s\n' "$2" | sed 's/^/    | /'
  fi
}

# written: the files of the sample that the runs created, changed, or removed,
# one in each line, as `git status --porcelain` prints them.
written() { git -C "$proj" status --porcelain --untracked-files=all; }

# calls_of_set: the number of Bash calls of the last run that run `flow.sh set`.
# A call can keep the path of the script or the key in a variable, so the call
# counts when it names the script and one of the four keys, and when a key or a
# variable follows the word set.
calls_of_set() {
  awk -F '\t' '
    $2 == "Bash" && $4 ~ /flow\.sh/ && $4 ~ /flow_(before|after|issue|until)/ \
      && ($4 ~ / set +flow_(before|after|issue|until) / || $4 ~ / set +"?[$]/) { n++ }
    END { print n + 0 }' "$work/events"
}

# edits_of_settings: the number of Write and Edit calls of the last run on the
# settings file.
edits_of_settings() {
  awk -F '\t' '($2 == "Write" || $2 == "Edit") && $4 ~ /config\.yml$/ { n++ } END { print n + 0 }' "$work/events"
}

# names_of <key>: the names of the skills in the value of a key, one in each line.
names_of() {
  setting "$1" | tr ',' '\n' | sed 's/^[ ]*//; s/[ ]*$//' | grep -v -x -e none -e ''
}
