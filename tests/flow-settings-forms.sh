#!/usr/bin/env bash
# flow.sh reads a value of the settings file as the other scripts of the plugin
# do: without a comment at the end of the line, without quotes around the value,
# and without the carriage return of a file with Windows line endings.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

expected="1. interview
2. issue
3. skill prd
4. skill design
5. atdd
6. commit
7. pr"

new_project comment
settings 'flow_before: prd, design  # the documents' 'flow_after: none # nothing' 'flow_issue: create' 'flow_until: pr'
run_flow show
assert_eq "a comment at the end of a line: exit code" 0 "$code"
assert_eq "a comment at the end of a line: the steps" "$expected" "$out"

new_project quotes
settings 'flow_before: "prd, design"' "flow_after: 'none'" 'flow_issue: "create"' "flow_until: 'pr'"
run_flow show
assert_eq "quotes around a value: exit code" 0 "$code"
assert_eq "quotes around a value: the steps" "$expected" "$out"

new_project crlf
mkdir -p .atdd-kit
printf 'flow_before: prd, design\r\nflow_after: none\r\nflow_issue: create\r\nflow_until: pr\r\n' > "$settings_file"
run_flow show
assert_eq "Windows line endings: exit code" 0 "$code"
assert_eq "Windows line endings: the steps" "$expected" "$out"

# A line whose value is only a comment holds no value.
new_project only-comment
settings 'flow_before: # none' 'flow_after: none' 'flow_issue: none' 'flow_until: pr'
run_flow show
assert_eq "a value that is only a comment: exit code" 1 "$code"
err_start "flow.sh: not valid: flow_before:" && pass || fail "a value that is only a comment: the standard error does not name flow_before"

finish
