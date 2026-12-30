#!/usr/bin/env bash
# AC-89-3 of specs/flow/spec.md: a text of the reply that shows the step line of
# another step or a report ends the wait for the next step line, which waits
# after the first step line and after the step line of `atdd`.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# waits <name>: the next step line waits in the session s1.
waits() {
  call s1 Bash "git commit -m change"
  assert_refused "$1"
}
# free <name>: the next step line does not wait in the session s1.
free() {
  call s1 Bash "git commit -m change"
  assert_run "$1"
}

in_atdd s1
waits "the next step line waits"
say s1 "Step 3 of 3: commit. This is the last step."
free "AC-89-3: after the next step line"
say s1 "Flow: complete"

# The line among other lines, after the result of the step `atdd`.
in_atdd s1
waits "before the result of the step atdd"
say s1 "Every AC is verified, and all tests pass.

Step 3 of 3: commit. This is the last step."
free "AC-89-3: the next step line among other lines"
say s1 "Flow: complete"

# The step line of a step that is not the next one ends the wait too.
in_atdd s1 '1. interview
2. atdd
3. commit
4. pr'
waits "before the line of a later step"
say s1 "Step 4 of 4: pr. This is the last step."
free "AC-89-3: after the step line of a later step"
say s1 "Flow: complete"

# Each form of the first line of a report ends the wait.
for report in "Flow: complete" "Flow: stopped at commit" "Flow: task 1 of 3 complete"; do
  in_atdd s1
  waits "before the report '$report'"
  say s1 "$report

The reason follows here."
  free "AC-89-3: after the report '$report'"
done

# Texts that show neither of the two.
for text in \
  "Step 2 of 3: atdd. Next: commit." \
  "The tests pass now." \
  "I will write Step 3 of 3: commit. in a moment." \
  "step 3 of 3: commit. This is the last step." \
  "Flow: completed" \
  "Step 2: Write the ACs"; do
  in_atdd s1
  say s1 "$text"
  waits "AC-89-3: the text '$text' does not end the wait"
  say s1 "Flow: complete"
done

# The line arrives in two parts of one text.
in_atdd s1
say_part s1 "Step 3 of"
waits "AC-89-3: the first part of the line does not end the wait"
say s1 " 3: commit. This is the last step."
free "AC-89-3: the line that arrived in two parts"
say s1 "Flow: complete"

# The wait after the first step line. Each text ends it.
for text in \
  "Step 2 of 4: issue. Next: atdd." \
  "Step 2 of 4: issue. Done in an earlier run." \
  "Step 4 of 4: commit. This is the last step." \
  "I found the commit of an earlier run.

Step 3 of 4: atdd. Done in an earlier run." \
  "Flow: stopped at issue"; do
  in_interview s1 '1. interview
2. issue
3. atdd
4. commit'
  waits "the wait after the first step line, before the text '$text'"
  say s1 "$text"
  free "AC-89-3: after the first step line and the text '$text'"
  say s1 "Flow: complete"
done
# Texts that do not end it.
for text in \
  "$short_line" \
  "The request has no open points." \
  "Task 1 of 2: Fix the typo in the README" \
  "An earlier run did Step 2 of 3: atdd."; do
  in_interview s1
  say s1 "$text"
  waits "AC-89-3: after the first step line, the text '$text' does not end the wait"
  say s1 "Flow: complete"
done
# The step line of `atdd` ends this wait and starts the one for the step after it.
in_interview s1 '1. interview
2. atdd
3. commit
4. pr'
record='bash "/plugin/skills/atdd/scripts/record.sh" reset specs/receipt/spec.md'
call s1 Bash "$record"
assert_refused "a command that holds record.sh before the line of atdd"
say s1 "Step 2 of 4: atdd. Next: commit."
call s1 Bash "$record"
assert_run "AC-89-3: a command that holds record.sh after the line of atdd"
call s1 Bash "git push"
assert_run "AC-89-3: a call that only the wait after the first step line holds"
waits "AC-89-3: the line of the step after atdd waits now"

finish
