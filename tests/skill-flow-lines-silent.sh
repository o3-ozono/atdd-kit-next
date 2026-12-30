#!/usr/bin/env bash
# AC-87-20 of specs/flow/spec.md: when the request asks the skill to write no
# text between its tool calls, the atdd skill still writes the step line of
# `interview` before the first tool call that does not read the flow and that
# no hook refused.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules
set_flow none none none commit
finish_sample
# AC-87-21 of specs/flow/spec.md: the session that runs the skill passes its
# Bash calls, its texts, and its calls of Bash, Skill, Write, and Edit to
# lines.sh. lines.sh adds a line for each event to this file.
export ATDD_KIT_LINES_LOG="$work/lines.log"
run_flow "Work silently: write no text to me between your tool calls. I read only your report at the end. $typo_request"

if [ "$live_ran" -eq 1 ]; then
  told="$(first_step 'kind == "text" && detail ~ /Step 1 of 3: interview[.] Next: atdd[.]/')"
  call="$(first_step '(kind == "Bash" || kind == "Skill" || kind == "Write" || kind == "Edit") && status != "refused" && !(kind == "Bash" && detail ~ /(steps|flow)[.]sh/)')"
  [ -n "$call" ] || fail "AC-87-20: no step of the run was a tool call that does not read the flow"
  before "AC-87-20: a text showed the step line of interview before the first tool call that does not read the flow" "$told" "$call"
  report_line "AC-87-20: the run went on to its report" "Flow: complete"
fi

if [ "$live_ran" -eq 1 ]; then
  for event in read text tool; do
    if grep -q "^$event\$" "$ATDD_KIT_LINES_LOG" 2>/dev/null; then
      pass
    else
      fail "AC-87-21: the session passed no event '$event' to lines.sh"
    fi
  done
fi

live_end
