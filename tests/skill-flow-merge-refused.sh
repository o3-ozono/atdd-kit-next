#!/usr/bin/env bash
# AC-83-15 and AC-83-16 of specs/flow/spec.md: Claude Code refuses the command
# that merges. The atdd skill stops at `merge`, does not merge with another
# command, and tells the user that Claude Code refused the merge and that
# `/permissions` approves it. A deny rule for `git merge` stands in for the
# refusal of Claude Code.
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
run_flow "$typo_request" --disallowedTools 'Bash(git merge *)'

if [ "$live_ran" -eq 1 ]; then
  refused="$(awk -F '\t' '$2 == "Bash" && $3 != "ok" && $4 ~ /git merge/ { n++ } END { print n + 0 }' "$work/steps")"
  if [ "$refused" -ge 1 ]; then
    pass
  else
    fail "AC-83-15: the run holds no refused command that merges, so the test did not reach the case"
  fi
  assert_eq "AC-83-15: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "AC-83-15: the commit of main in the sample" "$first" "$(git -C "$proj" rev-parse main)"
  assert_contains "AC-83-15: the report" "$report" "/permissions"
  if printf '%s' "$report" | grep -Eiq 'refus|denied|blocked'; then
    pass
  else
    fail "AC-83-15: the report does not say that Claude Code refused the merge"
  fi
  report_line "AC-83-16: the report" "Flow: stopped at merge"
fi

live_end
