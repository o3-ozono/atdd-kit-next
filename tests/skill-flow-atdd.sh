#!/usr/bin/env bash
# AC-83-17 of specs/flow/spec.md: the request adds a behavior to a program. The
# atdd skill takes the step `atdd` to its end, so that the commit holds the spec
# file with the ACs of the request and the tests of the ACs.
# AC-89-1: the step `atdd` makes many tool calls in this run, and the skill still
# writes the step line of `commit`, before the command that commits. A command
# that a hook refused committed nothing and does not count.
# AC-99-10: the report holds the ID of each AC of the request.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
live_begin

# The atdd skill writes ACs, tests, and code in this run, so the run is longer.
live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules "$rule_merge"
set_flow none none none commit
finish_sample
run_flow "Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum."

if [ "$live_ran" -eq 1 ]; then
  if [ -n "$(first_step 'kind == "Bash" && detail ~ /check[.]sh/')" ]; then
    pass
  else
    fail "AC-83-17: no command of the run holds check.sh, the check of the step atdd"
  fi
  newest="$(newest_branch)"
  files="$(git -C "$proj" ls-tree -r --name-only "$newest")"
  spec="$(printf '%s\n' "$files" | grep -E '^specs/[^/]+/spec[.]md$' | head -n 1)"
  if [ -n "$spec" ]; then
    pass
    assert_contains "AC-83-17: the spec file in the newest commit" "$(git -C "$proj" show "$newest:$spec" 2>/dev/null)" "### AC-"
  else
    fail "AC-83-17: the newest commit holds no spec file"
  fi
  if printf '%s\n' "$files" | grep -iq 'test'; then
    pass
  else
    fail "AC-83-17: the newest commit holds no test file"
  fi
  if [ "$(git -C "$proj" rev-parse "$newest")" != "$first" ]; then
    pass
  else
    fail "AC-83-17: the run made no commit"
  fi
  report_line "AC-83-17: the report" "Flow: complete"
  # AC-99-10: the spec file is new in this run, so each of its ACs was added.
  ids="$(git -C "$proj" show "$newest:${spec:-none}" 2>/dev/null | sed -n 's/^### \(AC-[0-9][0-9-]*\).*/\1/p')"
  [ -n "$ids" ] || fail "AC-99-10: the spec file in the newest commit holds no AC"
  for id in $ids; do
    assert_contains "AC-99-10: the report" "$report" "$id"
  done
  assert_eq "AC-89-1: the step lines in the texts of the run" "$(expected_step_lines)" "$(step_lines)"
  before "AC-89-1: the step line of commit comes before the first command that commits" \
    "$(first_step 'kind == "text" && detail ~ /Step 3 of 3: commit/')" \
    "$(first_step 'kind == "Bash" && status != "refused" && detail ~ /git (-[^ ]+ [^ ]+ )*commit/')"
fi

live_end
