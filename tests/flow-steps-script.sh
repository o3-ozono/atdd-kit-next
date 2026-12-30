#!/usr/bin/env bash
# AC-87-11 of specs/flow/spec.md: `steps.sh`, the script with which the flow
# skill reads the flow, writes to the standard output and to the standard error
# what `flow.sh show` writes in the same folder, and exits with the same code.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"
steps_sh="$root/plugins/atdd-kit/skills/flow/scripts/steps.sh"

# same <label> <code>: flow.sh show exits with this code in the project, and
# steps.sh writes the same texts, exits with the same code, and changes no file.
same() {
  run_flow show
  assert_eq "$1: exit code of flow.sh show" "$2" "$code"
  before="$(state)"
  bash "$steps_sh" > "$work/steps-stdout" 2> "$work/steps-stderr"
  steps_code=$?
  assert_eq "AC-87-11: $1: exit code of steps.sh" "$code" "$steps_code"
  assert_eq "AC-87-11: $1: standard output of steps.sh" "$out" "$(cat "$work/steps-stdout")"
  assert_eq "AC-87-11: $1: standard error of steps.sh" "$err" "$(cat "$work/steps-stderr")"
  assert_eq "AC-87-11: $1: the files of the project after steps.sh" "$before" "$(state)"
}

new_project full
settings 'spec_language: en' \
  'flow_before: atdd-kit-upstream:prd, atdd-kit-upstream:design-doc' \
  'flow_after: review-code' 'flow_issue: create' 'flow_until: release' 'spec_page: none'
same "every kind of step" 0
assert_contains "every kind of step: the steps that flow.sh show printed" "$out" "10. release"

new_project short
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: commit'
same "the shortest flow" 0
assert_eq "the shortest flow: the steps that flow.sh show printed" "1. interview
2. atdd
3. commit" "$out"

# A folder whose name holds a space.
new_project "with space"
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: pr'
same "a folder whose name holds a space" 0

# The flow is not decided: a key is missing, a value is not valid, and no
# settings file exists.
new_project missing
settings 'flow_before: none' 'flow_issue: none'
same "two keys are missing" 1
assert_contains "two keys are missing: the standard error of flow.sh show" "$err" "flow.sh: missing: flow_after"

new_project invalid
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: deploy'
same "a value is not valid" 1

new_project empty
same "no settings file" 1

finish
