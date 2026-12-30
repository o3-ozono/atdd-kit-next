#!/usr/bin/env bash
# AC-79-1, AC-79-2, and AC-79-3 of specs/flow/spec.md: `flow.sh show` prints the
# steps of the flow that the settings file holds. While a key is missing or not
# valid, it prints no step, names each such key on the standard error, and exits
# with the code 1.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

# shown <label> <expected steps>: the flow is decided, so the steps are printed.
shown() {
  run_flow show
  assert_eq "$1: exit code" 0 "$code"
  assert_eq "$1: standard output" "$2" "$out"
}

# AC-79-1: every kind of step.
new_project full
settings 'spec_language: en' \
  'flow_before: atdd-kit-upstream:prd, atdd-kit-upstream:design-doc' \
  'flow_after: review-code' 'flow_issue: create' 'flow_until: release' 'spec_page: none'
shown "AC-79-1: every kind of step" "1. interview
2. issue
3. skill atdd-kit-upstream:prd
4. skill atdd-kit-upstream:design-doc
5. atdd
6. skill review-code
7. commit
8. pr
9. merge
10. release"

# AC-79-1: the shortest flow.
new_project short
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: commit'
shown "AC-79-1: the shortest flow" "1. interview
2. atdd
3. commit"

# AC-79-1: the flow ends with the step that flow_until names.
new_project until-pr
settings 'flow_until: pr' 'flow_issue: create' 'flow_after: none' 'flow_before: prd'
shown "AC-79-1: a flow up to the pull request" "1. interview
2. issue
3. skill prd
4. atdd
5. commit
6. pr"

new_project until-merge
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: merge'
shown "AC-79-1: a flow up to the merge" "1. interview
2. atdd
3. commit
4. pr
5. merge"

# AC-79-1: the spaces around a name do not count.
new_project spaces
settings 'flow_before: a,b ,  c' 'flow_after:   none  ' 'flow_issue: none' 'flow_until: commit'
shown "AC-79-1: names without and with spaces around them" "1. interview
2. skill a
3. skill b
4. skill c
5. atdd
6. commit"

# undecided <label>: no step is printed and the exit code is 1.
undecided() {
  run_flow show
  assert_eq "$1: exit code" 1 "$code"
  assert_eq "$1: standard output" "" "$out"
}

# AC-79-2: no settings file.
new_project no-file
undecided "AC-79-2: no settings file"
for key in flow_before flow_after flow_issue flow_until; do
  err_line "flow.sh: missing: $key" && pass || fail "AC-79-2: no settings file: the standard error has no line 'flow.sh: missing: $key'"
done
assert_no_file "AC-79-2: no settings file: show creates none" "$settings_file"

# AC-79-2: two of the four keys are missing.
new_project two-missing
settings 'spec_language: en' 'flow_before: none' 'flow_until: pr'
undecided "AC-79-2: two keys are missing"
for key in flow_after flow_issue; do
  err_line "flow.sh: missing: $key" && pass || fail "AC-79-2: two keys are missing: the standard error has no line 'flow.sh: missing: $key'"
done
for key in flow_before flow_until; do
  err_line "flow.sh: missing: $key" && fail "AC-79-2: two keys are missing: the standard error names $key, which has a line" || pass
done

# AC-79-2: a line that only starts like a key is no line of the key.
new_project near-miss
settings 'flow_before_old: none' ' flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: pr'
undecided "AC-79-2: a longer key and an indented line"
err_line "flow.sh: missing: flow_before" && pass || fail "AC-79-2: a longer key and an indented line: the standard error has no line 'flow.sh: missing: flow_before'"

# not_valid <label> <key> <line of the key>...: the other three keys are valid.
not_valid() {
  local label="$1" key="$2" other
  shift 2
  new_project "bad-$checks"
  settings "$@"
  for other in 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: pr'; do
    case "$other" in "$key":*) ;; *) printf '%s\n' "$other" >> "$settings_file" ;; esac
  done
  undecided "AC-79-3: $label"
  err_start "flow.sh: not valid: $key:" && pass || fail "AC-79-3: $label: the standard error has no line that starts with 'flow.sh: not valid: $key:'"
  assert_eq "AC-79-3: $label: the lines of the standard error that name a key that is not valid" 1 "$(grep -c '^flow\.sh: not valid: ' "$work/stderr")"
  assert_eq "AC-79-3: $label: the lines of the standard error that name a missing key" 0 "$(grep -c '^flow\.sh: missing: ' "$work/stderr")"
}

not_valid "a step that flow_until does not know" flow_until 'flow_until: deploy'
not_valid "a value of flow_issue that is neither create nor none" flow_issue 'flow_issue: yes'
not_valid "an empty name between two commas" flow_before 'flow_before: prd,,design'
not_valid "a space inside a name" flow_before 'flow_before: write requirements'
not_valid "a name with two colons" flow_after 'flow_after: a:b:c'
not_valid "none among the names" flow_after 'flow_after: none, review'
not_valid "a line without a value" flow_after 'flow_after:'
not_valid "two lines of one key" flow_until 'flow_until: pr' 'flow_until: merge'

# AC-79-2 and AC-79-3 together: one key is missing and one is not valid.
new_project both
settings 'flow_before: none' 'flow_after: none' 'flow_until: deploy'
undecided "AC-79-2 and AC-79-3: one key is missing and one is not valid"
err_line "flow.sh: missing: flow_issue" && pass || fail "AC-79-2: the standard error has no line 'flow.sh: missing: flow_issue' next to a key that is not valid"
err_start "flow.sh: not valid: flow_until:" && pass || fail "AC-79-3: the standard error has no line that starts with 'flow.sh: not valid: flow_until:' next to a missing key"

finish
