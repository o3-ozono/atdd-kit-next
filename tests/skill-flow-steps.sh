#!/usr/bin/env bash
# AC-83-3, AC-83-4, AC-83-6, AC-83-10, and AC-83-16 of specs/flow/spec.md: the
# atdd skill writes the step line of each step, calls the skills of the flow
# and makes the change of the request in the order of the steps, commits after
# them, and ends with `Flow: complete`. The flow holds no step `issue` and ends
# with `commit`, so there is no issue, no pull request, no merge, and no
# release. The request leaves no open point, so the skill asks no question.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

flow_sample
write_rules "$rule_merge" "$rule_release" "$rule_issue"
set_flow "note-before" "note-after" none commit
finish_sample
offer_question_tool "There is nothing to add. Go on." "There is nothing to add. Go on."
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  assert_eq "AC-83-3: the step lines in the texts of the run" "$(expected_step_lines)" "$(step_lines)"
  assert_eq "AC-83-4: the calls of the skills of the flow" "$(printf 'note-before\nnote-after')" \
    "$(skill_calls | grep -x -e note-before -e note-after)"
  fixed="$(first_step '((kind == "Write" || kind == "Edit") && detail ~ /README[.]md$/) || (kind == "Bash" && detail ~ /README[.]md/ && detail ~ /sed -i|perl -|python3? -/)')"
  before "AC-83-4: the skill of flow_before is called before the change of the request" \
    "$(first_step 'kind == "Skill" && detail == "note-before"')" "$fixed"
  before "AC-83-4: the change of the request is made before the skill of flow_after is called" \
    "$fixed" "$(first_step 'kind == "Skill" && detail == "note-after"')"
  newest="$(newest_branch)"
  assert_eq "AC-83-4: the notes in the newest commit, which the two skills of the flow wrote before the commit" \
    "$(printf 'note-before\nnote-after')" "$(git -C "$proj" show "$newest:notes.txt" 2>/dev/null)"
  assert_eq "AC-83-4: the typo is fixed in the newest commit" "1" "$(fixed_at "$newest")"
  assert_eq "AC-83-6: the issues in the newest commit" "" "$(issues_on "$newest")"
  assert_eq "AC-83-6: the branches in the remote, where a push is the pull request" "" "$(origin_branches)"
  assert_eq "AC-83-6: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-83-6: the commit of main in the sample, which a merge would change" "$first" "$(git -C "$proj" rev-parse main)"
  assert_eq "AC-83-6: the tags, which a release would add" "" "$(all_tags)"
  assert_eq "AC-83-10: the calls of the question tool" "0" "$(calls_of_question_tool)"
  report_line "AC-83-16: the report" "Flow: complete"
fi

live_end
