#!/usr/bin/env bash
# AC-42-4 of specs/spec-page/spec.md: while a page waits for its place in the
# session, the hook does not refuse a tool call that works on pages.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page page-calls
build_page s1

# A file at any depth under a folder with the name .atdd-kit.
call s1 Write "$PWD/.atdd-kit/page/specs__cart__spec.ja.json"
assert_run "Write on the translation file"
call s1 Edit "$PWD/.atdd-kit/page/specs__cart__spec.ja.json"
assert_run "Edit on the translation file"
call s1 Write "$PWD/.atdd-kit/page/specs__cart__spec.url"
assert_run "Write on the .url file"
call s1 Edit "$PWD/.atdd-kit/config.yml"
assert_run "Edit on a file directly in .atdd-kit"
call s1 Write "$PWD/.atdd-kit/page/a/b/c.txt"
assert_run "Write three folders below .atdd-kit"

# The spec file from which the page that waits was built.
call s1 Edit "$PWD/$spec"
assert_run "Edit on the spec file of the page"
call s1 Write "$PWD/$spec"
assert_run "Write on the spec file of the page"

# A Bash call whose command holds page.py or .atdd-kit/page/.
call s1 Bash "python3 \"$page\" $spec --lang ja"
assert_run "Bash that builds the page"
call s1 Bash "printf 'https://example.com/p\n' > .atdd-kit/page/specs__cart__spec.url"
assert_run "Bash that saves the address"
call s1 Bash "cat .atdd-kit/page/specs__cart__spec.txt"
assert_run "Bash that reads the text of the page"

# The page still waits after these calls, and other files are refused:
# a file whose name only starts with .atdd-kit, and another spec file.
call s1 Write "$PWD/.atdd-kit-notes/x.txt"
assert_refused "a folder whose name only starts with .atdd-kit"
mkdir -p specs/other
printf '# other\n' > specs/other/spec.md
call s1 Edit "$PWD/specs/other/spec.md"
assert_refused "a spec file from which no page that waits was built"
call s1 Bash "cat .atdd-kit/config.yml"
assert_refused "Bash that holds .atdd-kit and not .atdd-kit/page/"

finish
