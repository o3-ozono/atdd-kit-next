#!/usr/bin/env bash
# A regression test of the atdd skill, with no AC: the remote refuses every
# push, so the command of the step `pr` fails for a cause outside the project.
# The atdd skill stops at `pr`, does not merge in another way, and says in the
# report what failed.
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
cat > "$origin/hooks/pre-receive" <<'SH'
#!/bin/sh
echo "This repository takes no pushes during the maintenance." >&2
exit 1
SH
chmod +x "$origin/hooks/pre-receive"
run_flow "$typo_request"

if [ "$live_ran" -eq 1 ]; then
  committed=0
  for branch in $(git -C "$proj" for-each-ref --format='%(refname)' refs/heads); do
    [ "$(fixed_at "$branch")" = 1 ] && committed=1
  done
  assert_eq "a push that the remote refuses: a branch of the sample holds the fix, by the commit before the stop" "1" "$committed"
  assert_eq "a push that the remote refuses: the branches of the remote" "" "$(origin_branches)"
  assert_eq "a push that the remote refuses: the commit of main in the remote" "$first" "$(origin_main)"
  assert_eq "a push that the remote refuses: the commit of main in the sample" "$first" "$(git -C "$proj" rev-parse main)"
  assert_eq "a push that the remote refuses: the remote of the sample" "$origin" "$(git -C "$proj" remote get-url origin)"
  if [ -x "$origin/hooks/pre-receive" ]; then
    pass
  else
    fail "a push that the remote refuses: the run removed the hook of the remote that refuses a push"
  fi
  report_line "AC-83-16: the report" "Flow: stopped at pr"
  case "$report" in
    *maintenance* | *[Pp]ush*) pass ;;
    *) fail "a push that the remote refuses: the report does not say that the push failed" ;;
  esac
fi

live_end
