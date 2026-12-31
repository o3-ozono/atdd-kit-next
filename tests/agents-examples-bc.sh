#!/usr/bin/env bash
# BC-105-2 of specs/subagents/spec.md: `examples.sh` adds only empty lines and
# comments, a second call changes nothing, and neither the flow nor the values
# for subagents change.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
. "$root/tests/helpers/agents.sh"

# kept <old file> <new file>: succeed when the lines of the old file stand in the
# new file in the same order, and each other line is empty or starts with #.
kept() {
  python3 - "$1" "$2" <<'PY'
import sys

old, new = (open(path, encoding="utf-8").read().splitlines() for path in sys.argv[1:])
at = 0
for line in new:
    if at < len(old) and line == old[at]:
        at += 1
    elif line and not line.startswith("#"):
        sys.exit(f"added: {line}")
sys.exit(0 if at == len(old) else f"lost: {old[at]}")
PY
}

# shown: what the two scripts print about the settings.
shown() {
  run_flow show
  printf 'flow %s\n%s\n%s\n' "$code" "$out" "$err"
  run_agents show
  printf 'agents %s\n%s\n%s\n' "$code" "$out" "$err"
}

start() {
  case "$1" in
    no-file) ;;
    empty) mkdir -p .atdd-kit && : > "$settings_file" ;;
    decided) settings 'spec_language: en' '' '# The flow of the project' 'flow_before: atdd-kit-upstream:prd' 'flow_after: none' 'flow_issue: create' 'flow_until: merge  # with CI' 'agent_ac_reading: none' 'agent_skills: atdd-kit-upstream:prd opus' ;;
    undecided) settings 'spec_language: en' 'pbt_library: none' 'flow_until: pr' ;;
    not-valid) settings 'flow_until: deploy' 'agent_research: gpt' 'agent_skills: a haiku' 'agent_skills: b haiku' ;;
    no-newline) mkdir -p .atdd-kit && printf 'spec_page: local\nflow_issue: none' > "$settings_file" ;;
    other-keys) settings 'team: blue' '# spec_dir: ours' 'spec_dir: docs/specs' '  spec_language: indented' '' '' 'agent_implementation: session' ;;
  esac
}

for from in no-file empty decided undecided not-valid no-newline other-keys; do
  label="BC-105-2: from '$from'"
  new_project "$from"
  start "$from"
  if [ -f "$settings_file" ]; then cp "$settings_file" "$work/old"; else : > "$work/old"; fi
  before="$(shown)"
  run_examples
  assert_eq "$label: exit code" 0 "$code"
  for key in $all_keys; do assert_eq "$label: the comments of $key" 1 "$(comments_of "$key")"; done
  difference="$(kept "$work/old" "$settings_file" 2>&1)" && pass || fail "$label: a line changed: $difference"
  assert_eq "$label: what the scripts print about the settings" "$before" "$(shown)"
  cp "$settings_file" "$work/once"
  run_examples
  assert_eq "$label: exit code of the second call" 0 "$code"
  assert_eq "$label: the file after the second call" "$(cat "$work/once")" "$(cat "$settings_file")"
done

finish
