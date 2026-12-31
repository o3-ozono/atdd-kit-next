#!/usr/bin/env bash
# AC-114-13 of specs/spec-approval/spec.md: the hook refuses record.sh approve each
# time while the spec file or its page was written after the last word of the user.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"
. "$root/tests/helpers/said.sh"

new_page approval-refuse
page_file=".atdd-kit/page/specs__cart__spec.html"

# The turn that started the skill also wrote the spec file.
first_bash s1
write_spec
approving s1
assert_refused "the user has not answered yet"
assert_contains "the reason names the spec file" "$(reason)" "$spec"
assert_contains "the reason tells the skill to end the turn" "$(reason)" "End the turn"
assert_contains "the reason asks for a question" "$(reason)" "question"

# The hook does not give up: three calls in three rounds.
for n in 2 3; do
  sleep 2.1
  approving s1
  assert_refused "call number $n"
done

# Other ways to write the same call.
approving s1 "bash $record approve '$spec' && echo done"
assert_refused "the path in quotes"
approving s1 "R=\"$record\"; S=$spec; bash \"\$R\" approve \"\$S\""
assert_refused "the script and the path in variables"
approving s1 "bash \"$record\" approve $PWD/$spec"
assert_refused "an absolute path"
approving s1 "cd '$PWD' && bash \"$record\" approve $spec"
assert_refused "after a change of the folder"
approving s1 "git status; bash \"$record\" approve $spec; bash \"$record\" red $spec AC-1 tests/a.sh -- 'sh tests/a.sh'"
assert_refused "together with another call"

# After an answer, a later change needs another answer.
prompt s1 "OK"
write_spec
approving s1
assert_refused "the spec file was changed after the answer"

# The page counts like the spec file, and the reason gives its place.
prompt s1 "OK"
pause
run_page
approving s1
assert_refused "the page was built after the answer"
assert_contains "the reason gives the path of the page" "$(reason)" "$page_file"
printf 'https://example.com/page\n' > .atdd-kit/page/specs__cart__spec.url
approving s1
assert_refused "the page was built after the answer, and it has an address"
assert_contains "the reason gives the address of the page" "$(reason)" "https://example.com/page"

# An answer in another session is no answer in this one.
prompt s2 "OK"
approving s1
assert_refused "the user answered in another session"

finish
