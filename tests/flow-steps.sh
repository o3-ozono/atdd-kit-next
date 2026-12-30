#!/usr/bin/env bash
# AC-79-4 and AC-79-5 of specs/flow/spec.md: `flow.sh steps` prints the steps of
# the four values in its arguments and touches no settings file. With another
# number of arguments, or with a value that is not valid, it prints no step and
# exits with the code 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

# AC-79-4: no settings file exists, and the call creates none.
new_project no-file
run_flow steps 'atdd-kit-upstream:prd' none create merge
assert_eq "AC-79-4: exit code" 0 "$code"
assert_eq "AC-79-4: standard output" "1. interview
2. issue
3. skill atdd-kit-upstream:prd
4. atdd
5. commit
6. pr
7. merge" "$out"
assert_no_file "AC-79-4: the call creates no settings file" "$settings_file"
assert_eq "AC-79-4: the files of the project after the call" "" "$(state)"

# AC-79-4: the steps are those of the arguments, not those of the settings file.
new_project with-file
settings 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: commit'
before="$(state)"
run_flow steps ' mock , design ' 'review' none pr
assert_eq "AC-79-4: exit code next to a settings file" 0 "$code"
assert_eq "AC-79-4: standard output next to a settings file" "1. interview
2. skill mock
3. skill design
4. atdd
5. skill review
6. commit
7. pr" "$out"
assert_eq "AC-79-4: the files of the project after the call" "$before" "$(state)"

# refused <label> <argument of steps>...
refused() {
  local label="$1"
  shift
  before="$(state)"
  run_flow steps "$@"
  assert_eq "AC-79-5: $label: exit code" 2 "$code"
  assert_eq "AC-79-5: $label: standard output" "" "$out"
  err_start "flow.sh:" && pass || fail "AC-79-5: $label: no line of the standard error starts with 'flow.sh:'"
  assert_eq "AC-79-5: $label: the files of the project after the call" "$before" "$(state)"
}

refused "no argument"
refused "three arguments" none none create
refused "five arguments" none none create pr pr
refused "a space inside a name of flow_before" 'write requirements' none create pr
refused "an empty name in flow_after" none 'review,,audit' create pr
refused "an empty value of flow_before" '' none create pr
refused "a value of flow_issue that is neither create nor none" none none maybe pr
refused "a step that flow_until does not know" none none create deploy
refused "the values in another order" create pr none none

finish
