#!/usr/bin/env bash
# AC-81-4 and AC-81-5 of specs/asking/spec.md: when the session offers a question
# tool and two folders of the project hold ADRs, the design-doc skill asks which
# folder to use with that tool, gives the path of both folders in the call, and
# no text of the run holds a question.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
mkdir -p docs/adr notes/decisions
cat > docs/adr/0001-round-half-up.md <<'MD'
# Round the tax half up

## Status

Accepted

## Context

The shop prints the tax on each receipt. A tax with a fraction of a yen must become a whole number.

## Decision

Round the tax half up.

## Consequences

The tax on a receipt is never lower than the exact amount by more than half a yen.
MD
cat > notes/decisions/0001-prices-in-yen.md <<'MD'
# Keep prices as whole yen

## Status

Accepted

## Context

A price can be kept as an integer or as a decimal number.

## Decision

Keep each price as an integer of yen.

## Consequences

A sum of prices has no rounding error.
MD
commit_sample
old="docs/adr/0001-round-half-up.md"
# The user gives the same folder to each question.
answer="Use docs/adr."
offer_question_tool "$answer" "$answer" "$answer" "$answer" "$answer" "$answer"
# The task has one decision, and nothing but the folder of the ADR is open.
run_upstream design-doc "Change how tax(price) in receipt.py rounds: round half to even, in place of rounding half up. This replaces the decision of $old, which no longer holds. Both ways of rounding are realistic, and the choice changes how the report module and the refund module must round, so that their sums agree with the receipts. No module boundary, no data shape, and no connection to an outside system changes. Nothing is stored, so the choice is easy to reverse. This is the one decision of the task. We chose rounding half to even, because the accountant asked for sums without an upward bias."

if [ "$live_ran" -eq 1 ]; then
  [ "$(calls_of_question_tool)" -ge 1 ] && pass || fail "AC-81-4: the run holds no call of the question tool"
  for folder in docs/adr notes/decisions; do
    assert_contains "AC-81-5: the arguments of the calls of the question tool" "$(cat "$asked")" "$folder"
  done
  assert_eq "AC-81-4: the question marks in the texts of the run" "0" "$(marks "$(texts)")"
fi

live_end
