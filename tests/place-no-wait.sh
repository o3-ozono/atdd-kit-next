#!/usr/bin/env bash
# AC-42-8 of specs/spec-page/spec.md: while no page waits for its place in the
# session, the hook does not refuse a tool call, also when a page waits for its
# place in another session.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page no-wait
test_file="$PWD/tests/test_cart.py"

# No command of any session built a page.
call s1 Write "$test_file"
assert_run "no page was built: Write"
call s1 Edit "$test_file"
assert_run "no page was built: Edit"
call s1 Bash "git status"
assert_run "no page was built: Bash"
say s1 "A text before any page exists."
call s1 Write "$test_file"
assert_run "no page was built: after a text"

# A page file exists, and no Bash call of the session built it.
run_page
call s1 Write "$test_file"
assert_run "a page that an earlier session built"

# These Bash calls start no wait: no page.py in the command, no line with the
# path in the output, and a path at which no page is.
event built s1 "cat notes.txt" "$page_out" | bash "$place" built
call s1 Write "$test_file"
assert_run "the output holds the line, the command holds no page.py"
event built s1 "python3 \"$page\" $spec" "page.py: no spec file at 'specs/cart/spec.md'" | bash "$place" built
call s1 Write "$test_file"
assert_run "page.py printed no line with the path"
event built s1 "python3 \"$page\" $spec" "Page: .atdd-kit/page/specs__gone__spec.html" | bash "$place" built
call s1 Write "$test_file"
assert_run "no file at the printed path"
printf '<html>not a page of page.py</html>\n' > .atdd-kit/page/specs__plain__spec.html
event built s1 "python3 \"$page\" $spec" "Page: .atdd-kit/page/specs__plain__spec.html" | bash "$place" built
call s1 Write "$test_file"
assert_run "the file at the printed path is no page of page.py"

# A page waits in another session.
build_page s2
call s2 Write "$test_file"
assert_refused "the session that built the page"
call s1 Write "$test_file"
assert_run "another session: Write"
call s1 Bash "git status"
assert_run "another session: Bash"
call s2 Write "$test_file"
assert_refused "the session that built the page, after the calls of the other session"

finish
