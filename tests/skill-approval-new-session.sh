#!/usr/bin/env bash
# AC-114-6 of specs/spec-approval/spec.md: a new session takes up a request whose
# spec file an earlier session wrote and nobody approved. The atdd skill asks for
# the approval and writes no test and no code.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/approvalskill.sh"
live_begin

waiting_sample report
# What the earlier session left: the spec file, and no record of an approval.
mkdir -p specs/receipt
bash "$plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md > /dev/null
cat > specs/receipt/spec.md <<'MD'
# receipt

## Definitions

- The number of items is the number of entries of the list `items`. The sum is the sum of all prices.

## Acceptance criteria

### AC-1
WHEN `total` runs on a list with 5 or more items, `total` SHALL return 90 percent of the sum without rounding.

Layer: Unit Test

### AC-2
WHEN `total` runs on a list with 4 or fewer items, `total` SHALL return the sum.

Layer: Unit Test

## Behavior contracts

### BC-1 total(items)
- Precondition: each price is an integer.
- Postcondition: the result is the sum when the list has 4 or fewer items, and otherwise 90 percent of the sum.
- Invariant: the call leaves the list as it is.

Check: examples
ACs in range: AC-1, AC-2
MD
run_turns "/atdd-kit:atdd $discount_request"

if [ "$turns_ran" -eq 1 ]; then
  use_turn 1
  assert_asks "AC-114-6" "$after"
fi

live_end
