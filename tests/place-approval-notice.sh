#!/usr/bin/env bash
# AC-114-15 of specs/spec-approval/spec.md: a prompt that Claude Code starts on its
# own, such as the notice of a background task, is no word of the user.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"
. "$root/tests/helpers/said.sh"

new_page approval-notice
notice='<task-notification>
<task-id>b1</task-id>
<status>completed</status>
<summary>Agent "OK, the ACs are right" finished</summary>
</task-notification>'

first_bash s1
write_spec
prompt s1 "$notice"
approving s1
assert_refused "a notice arrived after the spec file was written"
prompt s1 "
$notice"
approving s1
assert_refused "a notice after an empty line"

# The word of the user before the notice stays.
prompt s1 "OK"
approving s1
assert_run "the user answered"
prompt s1 "$notice"
approving s1
assert_run "a notice after the answer"
write_spec
prompt s1 "$notice"
approving s1
assert_refused "the spec file was changed after the answer, and a notice arrived"
prompt s1 "Yes, go on"
approving s1
assert_run "the user answered again"

finish
