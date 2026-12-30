#!/usr/bin/env bash
# AC-99-9 of specs/flow/spec.md: after the first step line and before the next
# one, the hook refuses a Bash call whose command holds `record.sh`, with a
# reason that holds the next step line. `record.sh` is the first script that
# only the step `atdd` runs, so a run cannot enter that step without its line.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

for command in \
  'bash "/plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md' \
  'cd /project && bash /plugin/skills/atdd/scripts/record.sh red specs/receipt/spec.md AC-1 test_receipt.py -- "python3 -m unittest"' \
  'S=/plugin/skills/atdd/scripts; python3 -m unittest; bash "$S/record.sh" reset --guard tidy-receipt'; do
  in_interview s1
  call s1 Bash "$command"
  assert_refused "AC-99-9: $command"
  assert_contains "AC-99-9: the reason for: $command" "$(reason)" "Step 2 of 3: atdd. Next: commit."
  say s1 "Flow: complete"
done

# A flow in which `atdd` is not the second step, and one that ends with it.
in_interview s2 '1. interview
2. issue
3. atdd
4. commit'
call s2 Bash 'bash "/plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md'
assert_refused "AC-99-9: a flow with the step issue"
assert_contains "AC-99-9: the reason in a flow with the step issue" "$(reason)" "Step 2 of 4: issue. Next: atdd."
in_interview s3 '1. interview
2. atdd'
call s3 Bash 'bash "/plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md'
assert_refused "AC-99-9: a flow that ends with atdd"
assert_contains "AC-99-9: the reason in a flow that ends with atdd" "$(reason)" "Step 2 of 2: atdd. This is the last step."

# In the step `atdd`, the script runs.
say s3 "Step 2 of 2: atdd. This is the last step."
call s3 Bash 'bash "/plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md'
assert_run "AC-99-9: after the step line of atdd"
# So do the other scripts of the skill in the step `interview`.
in_interview s4
call s4 Bash 'ls /plugin/skills/atdd/scripts; cat specs/receipt/spec.md'
assert_run "AC-99-9: a command that does not hold record.sh"

finish
