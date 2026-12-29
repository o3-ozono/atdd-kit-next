#!/usr/bin/env bash
# AC-42-3 of specs/spec-page/spec.md: while a page waits for its place in the
# session, the hook refuses a call of Write, Edit, or Bash that does not work on
# pages, with a reason that holds the address in the .url file of each page
# that waits, or the path of its HTML file when it has no .url file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/place.sh"

new_page refuse
build_page s1
assert_eq "the page was built" ".atdd-kit/page/specs__cart__spec.html" "$html_file"

# Each of the three tools is refused, and the reason holds the path of the HTML file.
call s1 Write "$PWD/tests/test_cart.py"
assert_refused "Write on a test file"
assert_contains "Write: the reason" "$(reason)" "$html_file"
call s1 Edit "$PWD/cart.py"
assert_refused "Edit on a source file"
assert_contains "Edit: the reason" "$(reason)" "$html_file"
call s1 Bash "cat > tests/test_cart.py <<'PY'
assert total([]) == 0
PY"
assert_refused "Bash that writes a test"
assert_contains "Bash: the reason" "$(reason)" "$html_file"
call s1 Bash "git status"
assert_refused "Bash that reads"

# With a .url file, the reason holds the address and not the path.
printf 'https://example.com/page/cart-1\n' > "${html_file%.html}.url"
call s1 Write "$PWD/tests/test_cart.py"
assert_refused "with a .url file"
assert_contains "with a .url file: the reason holds the address" "$(reason)" "https://example.com/page/cart-1"
assert_not_contains "with a .url file: the reason holds no path" "$(reason)" "$html_file"

# Two pages wait: the reason holds the place of each.
mkdir -p specs/stock
sed 's/^# cart/# stock/' "$spec" > specs/stock/spec.md
stock_out="$(python3 "$page" specs/stock/spec.md 2>&1)"
event built s1 "python3 \"$page\" specs/stock/spec.md" "$stock_out" | bash "$place" built
call s1 Write "$PWD/tests/test_cart.py"
assert_refused "two pages"
assert_contains "two pages: the address of the first" "$(reason)" "https://example.com/page/cart-1"
assert_contains "two pages: the path of the second" "$(reason)" ".atdd-kit/page/specs__stock__spec.html"

# A text gave both places. The next build starts the wait again.
say s1 "The pages are at https://example.com/page/cart-1 and .atdd-kit/page/specs__stock__spec.html"
call s1 Write "$PWD/tests/test_cart.py"
assert_run "after both places were told"
build_page s1
call s1 Write "$PWD/tests/test_cart.py"
assert_refused "after the page was built again"
assert_contains "after the page was built again: the reason" "$(reason)" "https://example.com/page/cart-1"
assert_not_contains "after the page was built again: the other page does not wait" "$(reason)" "specs__stock__spec"

finish
