#!/usr/bin/env bash
# BC-79-2 of specs/flow/spec.md: the steps of four valid values start with the
# interview and end with the step that flow_until names, or with the last step
# before the commit when flow_until is `report`. One line names the step `atdd`,
# with the skills of flow_before above it and the skills of flow_after below it
# and above the commit. Printing the steps touches no file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

# line_of <step>: the number of the line of the output that names the step.
line_of() { printf '%s\n' "$out" | grep -n -x "[0-9][0-9]*\. $1" | cut -d : -f 1; }

# examined <label> <flow_before> <flow_after> <flow_until>: check the output.
examined() {
  local label="$1" names name at commit last end="$4"
  if [ "$end" = report ]; then
    end="skill ${3##*,}"
    [ "$3" = none ] && end=atdd
  fi
  assert_eq "$label: exit code" 0 "$code"
  last="$(printf '%s\n' "$out" | wc -l | tr -d ' ')"
  assert_eq "$label: the first line" "1. interview" "$(printf '%s\n' "$out" | sed -n 1p)"
  assert_eq "$label: the last line" "$last. $end" "$(printf '%s\n' "$out" | sed -n '$p')"
  # The lines are numbered from 1 without a gap.
  assert_eq "$label: the numbers of the lines" "$(seq 1 "$last" | tr '\n' ' ')" "$(printf '%s\n' "$out" | sed 's/\..*//' | tr '\n' ' ')"
  at="$(line_of atdd)"
  commit="$(line_of commit)"
  # Without a line of the commit, every line is above it.
  if [ "$4" = report ]; then
    assert_eq "$label: the line that names the step commit" "" "$commit"
    commit=$((last + 1))
  fi
  assert_eq "$label: the lines that name the step atdd" 1 "$(printf '%s\n' "$at" | grep -c .)"
  names="$(printf '%s' "$2" | tr ',' ' ')"
  [ "$2" = none ] && names=""
  for name in $names; do
    [ -n "$(line_of "skill $name")" ] && [ "$(line_of "skill $name")" -lt "$at" ] && pass \
      || fail "$label: the skill $name of flow_before is not in a line above the step atdd"
  done
  names="$(printf '%s' "$3" | tr ',' ' ')"
  [ "$3" = none ] && names=""
  for name in $names; do
    [ -n "$(line_of "skill $name")" ] && [ "$(line_of "skill $name")" -gt "$at" ] && [ "$(line_of "skill $name")" -lt "$commit" ] && pass \
      || fail "$label: the skill $name of flow_after is not in a line between the step atdd and the step commit"
  done
}

new_project steps
mkdir -p docs
printf 'A file of the project.\n' > docs/notes.md
for before in none prd 'prd,mock,atdd-kit-upstream:design-doc'; do
  for after in none review 'review,audit'; do
    for issue in create none; do
      for until in report commit pr merge release; do
        # With the values as arguments: no settings file exists.
        rm -rf .atdd-kit
        files="$(state)"
        run_flow steps "$before" "$after" "$issue" "$until"
        examined "BC-79-2: steps '$before' '$after' $issue $until" "$before" "$after" "$until"
        assert_eq "BC-79-2: steps '$before' '$after' $issue $until: the files after the call" "$files" "$(state)"
        from_arguments="$out"
        # With the same values in the settings file.
        settings "flow_before: $before" "flow_after: $after" "flow_issue: $issue" "flow_until: $until"
        files="$(state)"
        run_flow show
        examined "BC-79-2: show '$before' '$after' $issue $until" "$before" "$after" "$until"
        assert_eq "BC-79-2: show '$before' '$after' $issue $until: the files after the call" "$files" "$(state)"
        assert_eq "BC-79-2: show '$before' '$after' $issue $until: the same steps as from the arguments" "$from_arguments" "$out"
      done
    done
  done
done

finish
