#!/usr/bin/env bash
# AC-76-1 of specs/upstream-skills/spec.md: for a request that names an issue,
# the prd skill writes the PRD into the folder of that issue.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
live_keep_session=1
# The request names issue 12. It states the problem and the goal, and no non-goal.
run_upstream prd "This request is issue #12 of the repository. Add loyalty points to the receipt program of the shop. The cashiers tell us that regular customers keep asking for a reward for coming back, and the program gives them nothing today. When this is done, a regular customer reads on the receipt how many points the purchase earned and how many points the customer has in total."
# One answer states everything that the request left out.
facts="The non-goals: points do not expire and points cannot be spent in this version, because the shop first wants to see whether customers care about points. What must not happen: a receipt must never show the points of another customer, and a purchase that is returned must never keep its points. The problem and the goal are as the request states them. Nothing else is open, so write the PRD now."

turns=0
while [ "$live_ran" -eq 1 ] && [ -z "$(found_in_sample prd.md)" ] && [ "$turns" -lt 3 ]; do
  answer_skill "$facts"
  turns=$((turns + 1))
done

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-76-1: the files prd.md of the sample after $turns answers" "docs/issues/12/prd.md" "$(found_in_sample prd.md)"
fi

live_end
