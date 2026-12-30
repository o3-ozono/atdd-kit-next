#!/usr/bin/env bash
# AC-87-1 and AC-87-2 of specs/flow/spec.md: an earlier run took the request to
# its pull request, and the flow ends with `merge`. The flow skill does not
# call the atdd skill again and makes no second commit and no second pull
# request. It writes the earlier-run line of each step that is done, and
# merges. It also takes the step `interview` again, which holds without an AC.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge"
set_flow none none none merge
finish_sample

fix_typo
earlier_commit work/fix-typo 'fix: correct the typo in the README'
before="$(all_commits)"
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_contains "interview in every run: the texts of the run" "$(texts)" "Step 1 of 5: interview. Next: atdd."
  added="$(comm -13 <(printf '%s\n' "$before") <(all_commits))"
  assert_eq "AC-87-1: the commits that the run added, which is the merge alone" "$(origin_main)" "$added"
  assert_eq "AC-87-1: the calls of the atdd skill" "0" "$(skill_calls | grep -Fxc 'atdd-kit:atdd')"
  assert_eq "AC-87-1: the earlier-run lines of the run" \
    "$(printf '%s\n' 'Step 2 of 5: atdd. Done in an earlier run.' 'Step 3 of 5: commit. Done in an earlier run.' 'Step 4 of 5: pr. Done in an earlier run.')" \
    "$(earlier_lines)"
  assert_eq "AC-87-2: the typo is fixed on main in the remote" "1" "$(fixed_at main "$origin")"
  assert_eq "AC-87-2: the commit that the merge brought into main in the remote" "$earlier" \
    "$(git --git-dir "$origin" rev-parse -q --verify 'main^2' 2>/dev/null)"
  assert_contains "AC-87-2: the texts of the run" "$(texts)" "Step 5 of 5: merge. This is the last step."
  report_line "AC-83-16: the report" "Flow: complete"
fi

live_end
