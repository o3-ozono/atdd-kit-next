#!/usr/bin/env bash
# AC-114-16 of specs/spec-approval/spec.md: a session that started the atdd skill
# passes each later prompt to place.sh.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
live_begin

waiting_sample report
# place.sh adds a line for each event to this file.
export ATDD_KIT_PLACE_LOG="$work/place.log"
run_turns "/atdd-kit:atdd show me the flow" "Thank you. Answer with one word." "And with one more word."

if [ "$turns_ran" -eq 1 ]; then
  use_turn 3
  assert_eq "AC-114-16: the prompts after the first one that reached place.sh" 2 "$(grep -c '^said$' "$ATDD_KIT_PLACE_LOG" 2>/dev/null)"
fi

live_end
