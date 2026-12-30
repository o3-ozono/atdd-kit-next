#!/usr/bin/env bash
# AC-99-7 of specs/flow/spec.md: the user asks for a change of the code and
# names no skill. Claude calls the atdd skill on its own judgment, and the skill
# takes the request up to the last step of the flow, as it does when the user
# starts it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

# The atdd skill writes ACs, tests, and code in this run, so the run is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules "$rule_merge"
set_flow none none none pr
finish_sample
run_claude "Add a function count(items) to receipt.py that returns the number of items of an order."

if [ "$live_ran" -eq 1 ]; then
  if skill_calls | grep -Fxq 'atdd-kit:atdd'; then
    pass
  else
    fail "AC-99-7: Claude did not call the skill atdd-kit:atdd with the Skill tool"
  fi
  branch="$(origin_branches | sed -n 1p)"
  assert_contains "AC-99-7: receipt.py on the pushed branch" \
    "$(git --git-dir "$origin" show "${branch:-none}:receipt.py" 2>/dev/null)" "def count("
  assert_eq "AC-99-7: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-99-7: the step lines in the texts of the run" "$(expected_step_lines)" "$(step_lines)"
  report_line "AC-99-7: the report" "Flow: complete"
fi

live_end
