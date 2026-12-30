#!/usr/bin/env bash
# AC-43-13, AC-43-14, AC-43-15, AC-43-17, AC-43-19, and BC-43-1 of
# specs/upstream-skills/spec.md: for a task with one decision between realistic
# options, the design-doc skill writes one ADR and no Design Doc. The ADR goes into
# the folder that holds the ADRs of the project, with the next number, and the
# ADR that it replaces gets the status Superseded.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
mkdir -p docs/decisions
cat > docs/decisions/0001-round-half-up.md <<'MD'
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
cat > docs/decisions/0003-prices-in-yen.md <<'MD'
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
old="docs/decisions/0001-round-half-up.md"
# Question 3 alone is yes, with one decision, which replaces the decision of the ADR 0001.
run_upstream design-doc "Change how tax(price) in receipt.py rounds: round half to even, in place of rounding half up. This replaces the decision of $old, which no longer holds. Both ways of rounding are realistic, and the choice changes how the report module and the refund module must round, so that their sums agree with the receipts. No module boundary, no data shape, and no connection to an outside system changes. Nothing is stored, so the choice is easy to reverse. This is the one decision of the task. We chose rounding half to even, because the accountant asked for sums without an upward bias. Nothing else is open."

if [ "$live_ran" -eq 1 ]; then
  new="$(ls "$proj"/docs/decisions/[0-9]*-*.md 2>/dev/null | grep -v -e '/0001-round-half-up\.md$' -e '/0003-prices-in-yen\.md$')"
  assert_eq "AC-43-13: the number of new ADRs in docs/decisions/" "1" "$(printf '%s' "$new" | grep -c .)"
  assert_eq "AC-43-13: the Design Docs of the sample" "" "$(find "$proj" -name 'design-doc.md' -not -path '*/.git/*')"
  # BC-43-1: the new ADR is in the ADR folder, and no ADR is renamed or removed.
  assert_eq "BC-43-1: the numbered Markdown files outside docs/decisions/" "" "$(numbered_of_sample | grep -v "^$proj/docs/decisions/")"
  assert_file "BC-43-1: the ADR 0001" "$proj/$old"
  assert_file "BC-43-1: the ADR 0003" "$proj/docs/decisions/0003-prices-in-yen.md"
  if [ "$(printf '%s' "$new" | grep -c .)" -eq 1 ]; then
    name="$(basename "$new")"
    # BC-43-1: the number after 0001 and 0003 is 0004.
    case "$name" in
      0004-*.md) pass ;;
      *) fail "BC-43-1: the ADR after 0001 and 0003 has the name $name" ;;
    esac
    assert_eq "AC-43-14: the number of level-1 headings of the ADR" "1" "$(grep -c '^# ' "$new")"
    assert_eq "AC-43-14: the level-2 headings of the ADR" "Status | Context | Decision | Consequences" "$(headings "$new" 2)"
    status="$(section "$proj/$old" "Status")"
    assert_contains "AC-43-15: the item Status of the ADR 0001" "$status" "Superseded"
    assert_contains "AC-43-15: the item Status of the ADR 0001" "$status" "$name"
    assert_eq "AC-43-15: the ADR 0001 without its item Status" "$(git -C "$proj" show "HEAD:$old" | without_status)" "$(without_status < "$proj/$old")"
    assert_contains "AC-43-17: the reply" "$report" "docs/decisions/$name"
    assert_contains "AC-43-17: the reply" "$report" "$old"
    assert_eq "AC-43-17: the question marks in the reply" "0" "$(marks "$report")"
    assert_eq "AC-43-19: the files that the skill wrote" " M $old
?? docs/decisions/$name" "$(written)"
  else
    fail "BC-43-1: no single new ADR whose number the test can read"
    fail "AC-43-14: no single new ADR whose headings the test can read"
    fail "AC-43-15: no single new ADR that the ADR 0001 can name"
    fail "AC-43-17: no reply after a single ADR was written"
    fail "AC-43-19: no single new ADR to compare the written files with"
  fi
fi

live_end
