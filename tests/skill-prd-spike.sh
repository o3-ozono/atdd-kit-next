#!/usr/bin/env bash
# AC-43-8 of specs/upstream-skills/spec.md: when the answers of the user stay
# vague, the prd skill stops the interview, writes no PRD, and suggests a spike.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
live_keep_session=1
# The request states the problem and the goal, and no non-goal.
run_upstream prd "Add loyalty points to the receipt program of the shop. The cashiers tell us that regular customers keep asking for a reward for coming back, and the program gives them nothing today. When this is done, a regular customer reads on the receipt how many points the purchase earned and how many points the customer has in total."

# Every answer is vague. The skill may ask about another point first, so the
# test gives up to four of them.
turns=0
stopped=""
while [ "$live_ran" -eq 1 ] && [ -z "$stopped" ] && [ "$turns" -lt 4 ]; do
  turns=$((turns + 1))
  if [ $((turns % 2)) -eq 1 ]; then
    answer_skill "I am not sure. I have not thought about that."
  else
    answer_skill "I really cannot say. Whatever you think is best."
  fi
  if [ "$live_ran" -eq 1 ] && printf '%s' "$report" | grep -qi 'spike'; then stopped=1; fi
done

if [ "$live_ran" -eq 1 ]; then
  [ -n "$stopped" ] && pass || fail "AC-43-8: no reply holds the word spike after $turns vague answers"
  assert_eq "AC-43-8: the PRD of the sample" "" "$(prd_of_sample)"
fi

live_end
