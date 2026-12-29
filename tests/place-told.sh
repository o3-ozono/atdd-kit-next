#!/usr/bin/env bash
# AC-42-5 of specs/spec-page/spec.md: when a text of the reply holds the place
# of a page that waits for its place in the session, the hook stops waiting for
# that page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page told
test_file="$PWD/tests/test_cart.py"

# The path as page.py printed it, inside a sentence.
build_page s1
say s1 "The ACs are on this page: \`$html_file\`. Compare them with your request."
call s1 Write "$test_file"
assert_run "the path of the HTML file"

# The path as an absolute path.
build_page s1
say s1 "The page is at $PWD/$html_file"
call s1 Bash "git status"
assert_run "the absolute path of the HTML file"

# A text of several lines whose last line holds the place.
build_page s1
say s1 "Task type: new feature.
The page is at $html_file"
call s1 Write "$test_file"
assert_run "the place in the last line of a text"

# A text without the place leaves the page waiting.
build_page s1
say s1 "I wrote the spec file and built the page in .atdd-kit/page/."
call s1 Write "$test_file"
assert_refused "a text that holds only the folder"
say s1 "The page is at .atdd-kit/page/specs__stock__spec.html"
call s1 Write "$test_file"
assert_refused "a text that holds the path of another page"

# A text of another session does not count.
say s2 "The page is at $html_file"
call s1 Write "$test_file"
assert_refused "a text of another session"

# With a .url file, the address counts, and the path counts too.
printf 'https://example.com/page/cart-1\n' > "${html_file%.html}.url"
say s1 "Other page: https://example.com/page/cart-2"
call s1 Write "$test_file"
assert_refused "another address"
say s1 "The ACs: https://example.com/page/cart-1"
call s1 Write "$test_file"
assert_run "the address in the .url file"
build_page s1
say s1 "The page is at $html_file"
call s1 Write "$test_file"
assert_run "the path, while a .url file exists"

# Two pages wait. A text with one place ends the wait for that page only.
rm -f "${html_file%.html}.url"
build_page s1
mkdir -p specs/stock
sed 's/^# cart/# stock/' "$spec" > specs/stock/spec.md
stock_out="$(python3 "$page" specs/stock/spec.md 2>&1)"
event built s1 "python3 \"$page\" specs/stock/spec.md" "$stock_out" | bash "$place" built
say s1 "The page is at $html_file"
call s1 Write "$test_file"
assert_refused "two pages, one place told"
assert_contains "the reason holds the page that still waits" "$(reason)" "specs__stock__spec.html"
assert_not_contains "the reason does not hold the page whose place was told" "$(reason)" "specs__cart__spec.html"
say s1 "And the other page: .atdd-kit/page/specs__stock__spec.html"
call s1 Write "$test_file"
assert_run "two pages, both places told"

finish
