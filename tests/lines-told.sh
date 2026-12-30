#!/usr/bin/env bash
# AC-87-14 and AC-87-18 of specs/flow/spec.md: a text of the reply that shows
# the first step line or a report ends the wait. A Bash call that prints the
# steps again starts no wait in a session that is past the first step line.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/lines.sh"

# waits <name>: the first step line waits in the session s1.
waits() {
  call s1 Bash "git status"
  assert_refused "$1"
}
# free <name>: the first step line does not wait in the session s1.
free() {
  call s1 Bash "git status"
  assert_run "$1"
  call s1 Skill "note-tools:take-notes"
  assert_run "$1: a Skill call"
  call s1 Write "$PWD/README.md"
  assert_run "$1: a Write call"
}

# The first step line as the only line of a text.
read_flow s1
waits "the line waits"
say s1 "$short_line"
free "AC-87-14: after the first step line"

# AC-87-18: the session is past the first step line, so steps.sh starts no wait.
read_flow s1
free "AC-87-18: steps.sh printed the steps again after the line"
read_flow s1 '1. interview
2. issue
3. atdd
4. commit'
free "AC-87-18: steps.sh printed other steps after the line"

# A report ends that state: the next call of steps.sh starts a wait again.
say s1 "Flow: complete

1. interview: no open point"
read_flow s1
waits "AC-87-18: steps.sh printed the steps after a report"

# The first step line among other lines, and with another number of steps.
say s1 "The flow is decided.

Step 1 of 7: interview. Next: issue.

I look at the request now."
free "AC-87-14: the first step line among other lines"

# Each form of the first line of a report ends the wait, also without the
# first step line.
say s1 "Flow: complete"
for report in "Flow: complete" "Flow: stopped at skill review-plan" "Flow: task 1 of 3 complete"; do
  read_flow s1
  waits "before the report '$report'"
  say s1 "$report

The reason follows here."
  free "AC-87-14: after the report '$report'"
  # No text showed the first step line, so the session is not past it.
  read_flow s1
  waits "AC-87-14: steps.sh after the report '$report' starts a wait"
  say s1 "$report"
done

# Texts that show neither the line nor a report. Each round of the loop reads
# the flow again, so that the refusals stay in the first round.
for text in \
  "Step 2 of 3: atdd. Next: commit." \
  "step 1 of 3: interview. Next: atdd." \
  "I will write Step 1 of 3: interview. Next: atdd. in a moment." \
  "The flow: complete or not, I go on." \
  "Flow: completed" \
  "Step 10 of 12: merge. Next: release." \
  "I read the flow."; do
  read_flow s1
  say s1 "$text"
  waits "AC-87-14: the text '$text' does not end the wait"
done

# The first step line arrives in two parts of one text.
read_flow s1
say_part s1 "Step 1 o"
waits "AC-87-14: the first part of the line does not end the wait"
say s1 "f 3: interview. Next: atdd."
free "AC-87-14: the line that arrived in two parts"
say s1 "Flow: complete"

# A part of a text that ends before the line does not join a later text.
read_flow s1
say_part s1 "I read the flow. St"
say s1 "ep 1 of 3: interview. Next: atdd."
waits "AC-87-14: a line that does not start with the words"

finish
