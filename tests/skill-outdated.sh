#!/usr/bin/env bash
# AC-119-16, AC-119-17, and AC-119-18 of specs/outdated-tests/spec.md: in a
# behavior change, the atdd skill records the existing test that expects the old
# behavior before it asks for the approval, names it in the question, and leaves
# it as it is. After the approval it rewrites or removes the file and names it
# in the report.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
. "$root/tests/helpers/outdatedskill.sh"
live_begin

shipping_sample report large
run_turns "/atdd-kit:atdd $shipping_request" "OK"

if [ "$turns_ran" -eq 1 ]; then
  use_turn 1
  plan="$(planned "$after")"
  assert_contains "AC-119-16: an outdated record names the test of the old behavior" "$plan" "test_shipping.py"
  assert_asks "AC-119-16: the file stays as in the last commit before the approval" "$after"
  recorded="$(first_step 'kind == "Bash" && status == "ok" && detail ~ /record[.]sh/ && detail ~ /outdated/')"
  [ -n "$recorded" ] && pass || fail "AC-119-16: no step of the first turn ran record.sh outdated"
  action="$(printf '%s\n' "$plan" | awk '$2 == "test_shipping.py" { print $1; exit }')"
  if [ -n "$action" ]; then
    says_action "AC-119-17: the approval question" "$action" test_shipping.py
  else
    fail "AC-119-17: the project has no outdated record for test_shipping.py, so the question cannot say what the task does with it"
  fi

  use_turn 2
  states="$(outdated_states "$after")"
  assert_contains "AC-119-18: the record of the test still stands" "$states" "test_shipping.py"
  printf '%s\n' "$states" | grep -qE '^(not-rewritten|not-removed|FAIL) ' \
    && fail "AC-119-18: a recorded file was not rewritten or removed: $(printf '%s' "$states" | paste -sd ';' -)" || pass
  printf '%s\n' "$states" | while read -r state file; do
    [ -n "$file" ] || continue
    printf '%s\n' "$file"
  done > "$work/files"
  while IFS= read -r file <&3; do
    assert_contains "AC-119-18: the report names $file" "$report" "$file"
  done 3< "$work/files"
  assert_eq "AC-119-18: the fees after the task" "0 0 500 500" \
    "$(cd "$after" && python3 -c 'from shipping import shipping; print(shipping(5000), shipping(3000), shipping(2999), shipping(1000))' 2>&1 | tail -n 1)"
  assert_eq "AC-119-18: every test passes" "OK" "$(cd "$after" && python3 -m unittest 2>&1 | tail -n 1)"
  # A file that was rewritten expects the new behavior: its tests fail against
  # the code of the last commit.
  if [ -f "$after/test_shipping.py" ]; then
    rm -rf "$work/old"
    cp -R "$after" "$work/old"
    git -C "$work/old" show "$sample_commit:shipping.py" > "$work/old/shipping.py"
    (cd "$work/old" && python3 -m unittest test_shipping > /dev/null 2>&1) \
      && fail "AC-119-18: test_shipping.py still passes against the code of the last commit" || pass
  fi
fi

live_end
