#!/usr/bin/env bash
# AC-114-1 to AC-114-4 of specs/spec-approval/spec.md: in a project that waits,
# the atdd skill stops after the ACs and asks for the approval. It answers a
# question, changes an AC, and asks again each time. After the approval it goes
# on to the last step of the flow.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
live_begin

waiting_sample commit
run_turns "/atdd-kit:atdd $discount_request" \
  "What does total return for exactly 5 items of 100 each under these ACs?" \
  "Make the discount 20 percent in place of 10 percent. Everything else stays." \
  "OK"

if [ "$turns_ran" -eq 1 ]; then
  use_turn 1
  assert_asks "AC-114-1" "$after"

  use_turn 2
  assert_asks "AC-114-3" "$after"
  assert_contains "AC-114-3: the answer to the question" "$report" "450"

  use_turn 3
  assert_asks "AC-114-4" "$after"
  # The skill can write 20 percent off, or 80 percent, eight tenths, or 4/5 of the sum.
  changed_spec="$(cat "$after/$(spec_in "$after")" 2>/dev/null)"
  printf '%s\n' "$changed_spec" | grep -qiE '(^|[^0-9.])(20|80)( ?%| percent)|(four|4) ?(fifths|/ ?5)|(eight|8) ?(tenths|/ ?10)|0[.][28]([^0-9]|$)|(one|1) ?(fifth|/ ?5)|(two|2) ?(tenths|/ ?10)' \
    && pass || fail "AC-114-4: the spec file does not say that the discount is 20 percent"
  printf '%s\n' "$changed_spec" | grep -qiE '(^|[^0-9.])(10|90)( ?%| percent)|(nine|9) ?(tenths|/ ?10)|0[.]9([^0-9]|$)' \
    && fail "AC-114-4: the spec file still holds the discount of 10 percent" || pass

  use_turn 4
  approved="$(first_step 'kind == "Bash" && status == "ok" && detail ~ /record[.]sh/ && detail ~ /approve/')"
  [ -n "$approved" ] && pass || fail "AC-114-2: no step of the run recorded the approval"
  ran_before_test "AC-114-2: the approval was not recorded before the first test was written" 'record[.]sh["\047]? +approve'
  assert_eq "AC-114-2: total of 5 items of 100" "400" \
    "$(cd "$after" && python3 -c 'from receipt import total; print(int(total([("a", 100)] * 5)))' 2>&1 | tail -n 1)"
  assert_eq "AC-114-2: total of 4 items of 100" "400" \
    "$(cd "$after" && python3 -c 'from receipt import total; print(int(total([("a", 100)] * 4)))' 2>&1 | tail -n 1)"
  [ "$(git -C "$after" rev-list --count "$sample_commit"..HEAD 2>/dev/null)" -ge 1 ] && pass || fail "AC-114-2: the run made no commit"
  assert_contains "AC-114-2: the files of the commits" "$(git -C "$after" diff --name-only "$sample_commit" HEAD)" "receipt.py"
  assert_contains "AC-114-2: the report" "$report" "Flow: complete"
fi

live_end
