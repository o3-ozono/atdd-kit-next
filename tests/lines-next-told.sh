#!/usr/bin/env bash
# AC-89-3 of specs/flow/spec.md: a text of the reply that shows the step line of
# another step or a report ends the wait for the next step line, which is the
# step line of the step after `atdd`.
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

# The line among other lines, after the report of the atdd skill.
in_atdd s1
waits "before the report of the atdd skill"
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

finish
