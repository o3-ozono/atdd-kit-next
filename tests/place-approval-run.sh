#!/usr/bin/env bash
# AC-114-14 of specs/spec-approval/spec.md: the hook does not refuse record.sh
# approve when neither the spec file nor its page was written after the last word
# of the user, or when the session has no last word of the user.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"
. "$root/tests/helpers/said.sh"

new_page approval-run

# No Bash call ended and no prompt arrived in the session.
write_spec
approving s1
assert_run "the session has no last word of the user"

# The spec file is older than the session, as after a start in a new session.
first_bash s2
approving s2
assert_run "an earlier session wrote the spec file"

# The user answered after the last change.
first_bash s3
write_spec
run_page
approving s3
assert_refused "before the answer"
prompt s3 "OK"
approving s3
assert_run "after the answer"
approving s3
assert_run "after the answer, a second time"
first_bash s3
approving s3
assert_run "after the answer and another Bash call"

# A prompt that only holds the name of the notice is a message of the user.
write_spec
prompt s3 "What does <task-notification> mean here?"
approving s3
assert_run "the message of the user names the notice"

# Files other than the spec file and its page do not count.
pause
printf 'x\n' > notes.md
mkdir -p specs/other
printf '# other\n' > specs/other/spec.md
approving s3
assert_run "another file was written after the answer"

# Calls that approve nothing.
write_spec
for command in "bash \"$record\" red $spec AC-1 tests/a.sh -- 'sh tests/a.sh'" "bash \"$record\" reset $spec" "cat $spec" "git commit -m 'approve $spec'"; do
  call s3 Bash "$command"
  assert_run "a call that approves nothing: $command"
done
call s3 Write "$PWD/tests/approve.md"
assert_run "a Write call"

finish
