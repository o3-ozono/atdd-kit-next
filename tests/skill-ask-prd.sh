#!/usr/bin/env bash
# AC-81-3 and AC-81-6 of specs/asking/spec.md: when the session offers a
# question tool, the prd skill asks about a missing item of the PRD in a call of
# that tool that holds one question, gives the two options without content and no
# other option, and no text of the run holds a question.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
# One answer states everything that the request leaves out. The user gives it to
# each question.
facts="The non-goals: points do not expire and points cannot be spent in this version, because the shop first wants to see whether customers care about points. What must not happen: a receipt must never show the points of another customer, and a purchase that is returned must never keep its points. The problem and the goal are as the request states them. Nothing else is open, so write the PRD now."
offer_question_tool "$facts" "$facts" "$facts" "$facts" "$facts" "$facts"
# The request states the problem and the goal, and no non-goal.
run_upstream prd "Add loyalty points to the receipt program of the shop. The cashiers tell us that regular customers keep asking for a reward for coming back, and the program gives them nothing today. When this is done, a regular customer reads on the receipt how many points the purchase earned and how many points the customer has in total."

if [ "$live_ran" -eq 1 ]; then
  if [ "$(calls_of_question_tool)" -ge 1 ]; then
    pass
    assert_eq "AC-81-3: the calls of the question tool that do not hold one question" "0" "$(questions_in_calls | grep -c -v -x 1)"
    assert_eq "AC-81-6: the questions with other options than None and Not decided yet" "0" "$(option_labels_in_calls | grep -c -v -x 'none | not decided yet')"
  else
    fail "AC-81-3: the run holds no call of the question tool"
    fail "AC-81-6: the run holds no call of the question tool to read the options from"
  fi
  assert_eq "AC-81-3: the question marks in the texts of the run" "0" "$(marks "$(texts)")"
fi

live_end
