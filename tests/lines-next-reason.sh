#!/usr/bin/env bash
# AC-94-1 of specs/flow/spec.md: when the hook refuses a held call after the
# first step line, the reason holds the earlier-run line of the second step and
# the step line of each step from the second one to the last one. An earlier run
# can have done several steps, so the agent has more than one line to write.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# holds <name> <line>: the reason of the last refusal holds the line as a whole.
holds() {
  assert_eq "AC-94-1: $1: the lines '$2' in the reason" 1 "$(reason | grep -Fxc -- "$2")"
}

# An earlier run took the request to its pull request, and this run merges.
in_interview s1 '1. interview
2. atdd
3. commit
4. pr
5. merge'
call s1 Bash "git switch main && git merge --no-ff work/fix-typo && git push origin main"
assert_refused "AC-94-1: a merge after the first step line"
holds "a flow that ends with merge" "Step 2 of 5: atdd. Done in an earlier run."
holds "a flow that ends with merge" "Step 2 of 5: atdd. Next: commit."
holds "a flow that ends with merge" "Step 3 of 5: commit. Next: pr."
holds "a flow that ends with merge" "Step 4 of 5: pr. Next: merge."
holds "a flow that ends with merge" "Step 5 of 5: merge. This is the last step."
assert_contains "AC-94-1: the reason says what to do after the lines" "$(reason)" "make this call again"

# A new request in a flow that names skills.
in_interview s2 '1. interview
2. skill write-design
3. atdd
4. commit'
call s2 Skill "write-design"
assert_refused "AC-94-1: the skill of the second step"
holds "a flow that names a skill" "Step 2 of 4: skill write-design. Done in an earlier run."
holds "a flow that names a skill" "Step 2 of 4: skill write-design. Next: atdd."
holds "a flow that names a skill" "Step 3 of 4: atdd. Next: commit."
holds "a flow that names a skill" "Step 4 of 4: commit. This is the last step."

finish
