#!/usr/bin/env bash
# AC-111-10 of specs/spec-page/spec.md: for a task with a PRD and a Design Doc,
# the sheet that the atdd skill writes names them as the sources of the sections
# why and how.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(items):
    return sum(price for _, price in items)
PY
cat > test_receipt.py <<'PY'
import unittest

from receipt import total


class TotalTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([("tea", 300), ("cake", 450)]), 750)


if __name__ == "__main__":
    unittest.main()
PY
printf 'spec_language: en\nspec_page: local\npbt_library: none\n' > .atdd-kit/config.yml
save_report_flow
mkdir -p docs/issues/12
cat > docs/issues/12/prd.md <<'MD'
# Printed receipts

## Problem

The staff of the shop writes each receipt by hand and makes mistakes in the sum.

## Goal

The staff gets the text of a receipt from the list of items, with the right sum.

## Non-goals

- Tax on the receipt, because the prices include it.

## What must not happen

- A receipt whose sum differs from the sum that the till shows.

## Open points

- There is none.
MD
cat > docs/issues/12/design-doc.md <<'MD'
# Printed receipts

Working file for this task. Delete it in the commit that completes the task.

## Background

`receipt.py` holds the function `total`, which the till uses for the sum.

## Goals and non-goals

See `docs/issues/12/prd.md`.

## Design

A new function `receipt(items)` in `receipt.py` returns the text. It takes the sum from `total`, so that the receipt and the till cannot differ.

## Alternatives

- A second sum inside `receipt`. It could differ from the till.

## Open points

There is none.
MD
commit_sample
# The request leaves nothing to ask: a run that stops with a question writes no sheet.
run_skill "#12 Add receipt(items) to receipt.py. The PRD is docs/issues/12/prd.md and the Design Doc is docs/issues/12/design-doc.md. items is a list of (name, price) pairs with integer prices, as total(items) takes it. receipt returns one string: one line 'name: price' for each item in the order of the list, then a last line 'total: sum'. The lines are joined with a newline character, and the string has no newline at the end. An empty list gives the string 'total: 0'."

if [ "$live_ran" -eq 1 ]; then
  sheet="$(ls "$proj"/.atdd-kit/page/*.sheet.json 2>/dev/null | head -n 1)"
  assert_file "AC-111-10: the sheet" "${sheet:-$proj/.atdd-kit/page/none.sheet.json}"
  # source_of <section>: the source that the sheet gives for a section.
  source_of() {
    python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    print(json.load(f).get(sys.argv[2], {}).get("from", ""))
' "${sheet:-/dev/null}" "$1" 2>/dev/null
  }
  assert_contains "AC-111-10: the source of why" "$(source_of why)" "PRD"
  assert_contains "AC-111-10: the source of how" "$(source_of how)" "Design Doc"
fi

live_end
