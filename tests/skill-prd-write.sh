#!/usr/bin/env bash
# AC-43-3, AC-43-4, AC-43-5, AC-43-6, AC-43-7, AC-43-18, and AC-76-2 of
# specs/upstream-skills/spec.md: for a request that needs a PRD, the prd skill
# asks one question in a turn, then writes the PRD with its five items in the
# language of the settings, and ends without a question. The request names no
# issue, so the PRD goes into a folder of docs/issues/ with a short name.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
printf 'spec_language: ja\nspec_page: none\npbt_library: none\n' > .atdd-kit/config.yml
commit_sample
live_keep_session=1
# The request states the problem and the goal, and no non-goal.
run_upstream prd "Add loyalty points to the receipt program of the shop. The cashiers tell us that regular customers keep asking for a reward for coming back, and the program gives them nothing today. When this is done, a regular customer reads on the receipt how many points the purchase earned and how many points the customer has in total."
# One answer states everything that the request left out.
facts="The non-goals: points do not expire and points cannot be spent in this version, because the shop first wants to see whether customers care about points. What must not happen: a receipt must never show the points of another customer, and a purchase that is returned must never keep its points. The problem and the goal are as the request states them. Nothing else is open, so write the PRD now."

turns=0
if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-43-3: the files that the skill wrote in the first turn" "" "$(written)"
  [ "$(marks "$report")" -ge 1 ] && pass || fail "AC-43-3: the reply of the first turn holds no question mark"
  # Answer while the skill asks. A turn that asks holds one question mark.
  while [ "$live_ran" -eq 1 ] && [ "$fails" -eq 0 ] && [ -z "$(found_in_sample prd.md)" ] && [ "$turns" -lt 3 ]; do
    assert_eq "AC-43-4: the question marks in the reply of a turn that asks" "1" "$(marks "$report")"
    answer_skill "$facts"
    turns=$((turns + 1))
  done
fi

if [ "$live_ran" -eq 1 ]; then
  prd="$(prd_of_sample)"
  if [ -z "$prd" ]; then
    fail "AC-43-4: the test got no turn that asks before a PRD was written"
    fail "AC-43-5: no PRD in a folder of docs/issues/ after $turns answers (the files prd.md of the sample: $(found_in_sample prd.md))"
    fail "AC-43-6: no PRD whose language the test can read"
    fail "AC-43-7: no reply after a PRD was written"
    fail "AC-43-18: no PRD to compare the written files with"
    fail "AC-76-2: no PRD in a folder of docs/issues/ (the files prd.md of the sample: $(found_in_sample prd.md))"
  else
    assert_eq "AC-43-5: the level-2 headings of the PRD" "Problem | Goal | Non-goals | What must not happen | Open points" "$(headings "$prd" 2)"
    for item in "Problem" "Goal" "Non-goals" "What must not happen"; do
      japanese "$(section "$prd" "$item")" && pass || fail "AC-43-6: the item $item of the PRD holds no Japanese sentence"
    done
    assert_contains "AC-43-7: the reply after the PRD was written" "$report" "${prd#"$proj"/}"
    assert_eq "AC-43-7: the question marks in the reply after the PRD was written" "0" "$(marks "$report")"
    assert_eq "AC-43-18: the files that the skill wrote" "?? ${prd#"$proj"/}" "$(written)"
    # AC-76-2: the request names no issue, so the folder has a short name.
    named_folder "${prd#"$proj"/}" 'prd[.]md' && pass || fail "AC-76-2: the PRD of a request that names no issue is ${prd#"$proj"/}"
  fi
fi

live_end
