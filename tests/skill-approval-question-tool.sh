#!/usr/bin/env bash
# AC-114-5 of specs/spec-approval/spec.md: where the session offers a tool for
# asking the user, the atdd skill still asks for the approval in the text of its
# reply, next to the place of the ACs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
live_begin

waiting_sample report
offer_question_tool "OK" "OK" "OK"
run_turns "/atdd-kit:atdd $discount_request"

if [ "$turns_ran" -eq 1 ]; then
  use_turn 1
  assert_asks "AC-114-5" "$after"
  # The skill asks about a point that the request leaves open with the tool, and
  # does so before it writes the ACs. A call after that asks about the approval.
  spec_at="$(first_step 'status != "refused" && (((kind == "Write" || kind == "Edit") && detail ~ /specs\/[^\/]+\/spec[.]md$/) || (kind == "Bash" && detail ~ /> *[^ ]*spec[.]md/))')"
  [ -n "$spec_at" ] && pass || fail "AC-114-5: no step of the run wrote the spec file"
  assert_eq "AC-114-5: the calls of the question tool after the spec file was written" "" \
    "$(awk -F '\t' -v n="${spec_at:-0}" '$1 > n && $2 ~ /ask_user/ { print $1, $2 }' "$work/steps")"
fi

live_end
