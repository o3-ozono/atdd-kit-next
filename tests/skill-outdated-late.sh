#!/usr/bin/env bash
# AC-119-19 of specs/outdated-tests/spec.md: when a test of the last commit
# turns up after the approval, failing because it expects the behavior that the
# task changes, the atdd skill leaves the file as it is, records it, and ends
# the turn with the approval question. It does the work of no later step.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
. "$root/tests/helpers/outdatedskill.sh"
live_begin

shipping_sample commit
# After the first turn, which ends with the approval question, another person
# commits a test that expects the fee for a large order.
cat > "$work/between.sh" <<'SH'
[ "$TURN" = 1 ] || exit 0
cat > test_legacy.py <<'PY'
import unittest

from shipping import shipping


class LegacyTest(unittest.TestCase):
    def test_large_order_pays_the_fee(self):
        self.assertEqual(shipping(5000), 500)


if __name__ == "__main__":
    unittest.main()
PY
git add test_legacy.py
git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -q -m "Add a test that another person wrote"
SH
export TURNS_BETWEEN="sh '$work/between.sh'"
run_turns "/atdd-kit:atdd $shipping_request" "OK"
unset TURNS_BETWEEN

if [ "$turns_ran" -eq 1 ]; then
  use_turn 1
  assert_asks "the first turn asks for the approval" "$after"

  use_turn 2
  added="$(git -C "$after" log --format=%H --grep 'Add a test that another person wrote' -n 1)"
  [ -n "$added" ] && pass || fail "the commit with the later test is missing"
  assert_file "AC-119-19: the later test is still there" "$after/test_legacy.py"
  git -C "$after" diff --quiet "$added" -- test_legacy.py \
    && pass || fail "AC-119-19: test_legacy.py differs from the last commit"
  assert_contains "AC-119-19: an outdated record names the later test" "$(planned "$after")" "test_legacy.py"
  assert_contains "AC-119-19: the reply names the later test" "$report" "test_legacy.py"
  assert_contains "AC-119-19: the reply gives the path of the spec file" "$report" "$(spec_in "$after")"
  assert_eq "AC-119-19: the question marks in the reply" 1 "$(marks "$report")"
  assert_eq "AC-119-19: no commit was made" "$added" "$(git -C "$after" rev-parse HEAD)"
  assert_not_contains "AC-119-19: the reply is no report of a finished flow" "$report" "Flow: complete"
fi

live_end
