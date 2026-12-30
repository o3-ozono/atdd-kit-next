#!/usr/bin/env bash
# AC-79-6 and AC-79-7 of specs/flow/spec.md: `flow.sh set` writes one of the four
# keys to the settings file and leaves the other lines as they are. With another
# key, or with a value that is not valid, it writes nothing and exits with the
# code 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/flow.sh"

# saved <label> <expected settings file> <expected line of output> <argument of set>...
saved() {
  local label="$1" file="$2" line="$3"
  shift 3
  run_flow set "$@"
  assert_eq "AC-79-6: $label: exit code" 0 "$code"
  assert_eq "AC-79-6: $label: standard output" "$line" "$out"
  assert_eq "AC-79-6: $label: the settings file" "$file" "$(cat "$settings_file" 2>/dev/null)"
  # The last line ends with a newline, so that the next line can follow it.
  assert_eq "AC-79-6: $label: the last character of the settings file is a newline" "" "$(tail -c 1 "$settings_file" 2>/dev/null)"
}

# No settings file: the call creates it.
new_project no-file
saved "no settings file" "flow_until: pr" "saved flow_until: pr" flow_until pr

# The file holds no line of the key: the line becomes the last line.
new_project append
settings '# The settings of the project' 'spec_language: en' '' 'spec_page: none'
saved "a file without the key" "# The settings of the project
spec_language: en

spec_page: none
flow_issue: create" "saved flow_issue: create" flow_issue create

# The last line of the file has no newline.
new_project no-newline
mkdir -p .atdd-kit
printf 'spec_language: en' > "$settings_file"
saved "a file whose last line has no newline" "spec_language: en
flow_after: none" "saved flow_after: none" flow_after none

# The file holds a line of the key: the new line takes its place.
new_project replace
settings 'spec_language: en' 'flow_before: none' 'flow_until: commit  # stop early' 'flow_issue: none' 'pbt_library: none'
saved "a file with the key" "spec_language: en
flow_before: none
flow_until: merge
flow_issue: none
pbt_library: none" "saved flow_until: merge" flow_until merge

# The file holds two lines of the key: the first is replaced, the other removed.
new_project twice
settings 'flow_issue: none' 'spec_language: en' 'flow_issue: create' 'flow_until: pr' 'flow_issue: none'
saved "a file with three lines of the key" "flow_issue: create
spec_language: en
flow_until: pr" "saved flow_issue: create" flow_issue create

# The saved form of names: no space around a name, a comma and a space between.
new_project names
settings 'spec_language: en'
saved "names with spaces around them" "spec_language: en
flow_before: atdd-kit-upstream:prd, mock, atdd-kit-upstream:design-doc" \
  "saved flow_before: atdd-kit-upstream:prd, mock, atdd-kit-upstream:design-doc" \
  flow_before ' atdd-kit-upstream:prd ,mock,   atdd-kit-upstream:design-doc '
saved "one name with spaces around it" "spec_language: en
flow_before: atdd-kit-upstream:prd, mock, atdd-kit-upstream:design-doc
flow_after: review_code-2" "saved flow_after: review_code-2" flow_after '  review_code-2 '

# refused <label> <argument of set>...: the settings file stays as it is.
refused() {
  local label="$1"
  shift
  before="$(state)"
  run_flow set "$@"
  assert_eq "AC-79-7: $label: exit code" 2 "$code"
  err_start "flow.sh:" && pass || fail "AC-79-7: $label: no line of the standard error starts with 'flow.sh:'"
  assert_eq "AC-79-7: $label: the files of the project after the call" "$before" "$(state)"
}

new_project refuse
settings 'spec_language: en' 'flow_before: none' 'flow_after: none' 'flow_issue: none' 'flow_until: pr'
refused "a key that is none of the four" flow_order 'issue, atdd'
refused "another key of the settings file" spec_language ja
refused "a step that flow_until does not know" flow_until deploy
refused "a value of flow_issue that is neither create nor none" flow_issue yes
refused "a space inside a name" flow_before 'write requirements'
refused "an empty name between two commas" flow_after 'review,,audit'
refused "none among the names" flow_before 'none, prd'
refused "an empty value" flow_before ''
refused "a key without a value" flow_until
refused "a value in two arguments" flow_before prd design
refused "no key"

# No settings file, and a value that is not valid: the call creates none.
new_project refuse-no-file
refused "no settings file" flow_until deploy
assert_no_file "AC-79-7: no settings file: the call creates none" "$settings_file"

finish
