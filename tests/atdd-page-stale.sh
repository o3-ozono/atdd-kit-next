#!/usr/bin/env bash
# AC-6-2 of specs/completion-check/spec.md: while the settings ask for a page
# and the page is older than the spec file, record.sh records nothing for an AC
# or a BC and prints a command line that builds the page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart stale
page_setting "spec_language: en" "spec_page: local"
add_id AC-6-1 1
reset_records
build_page
assert_file "stale: the page exists" .atdd-kit/page/specs__cart__spec.html
touch_spec
add_id_test AC-6-1 1 tests/one.test.sh
red_id AC-6-1 tests/one.test.sh
[ "$red_code" -ne 0 ] && pass || fail "stale: record.sh recorded an AC with a page older than the spec file"
assert_contains "stale: the message" "$red_out" "older than the spec file"
assert_contains "stale: nothing recorded" "$red_out" "Nothing was recorded"
assert_eq "stale: records" 0 "$(records_of red AC-6-1)"

line="$(printf '%s\n' "$red_out" | grep 'page\.py' | head -n 1)"
[ -n "$line" ] && pass || fail "stale: the output has no command line with page.py"
sh -c "$line" >/dev/null 2>&1
assert_eq "stale: the command line ran" 0 "$?"
red_id AC-6-1 tests/one.test.sh
assert_eq "stale: exit code after the page was built again" 0 "$red_code"
assert_eq "stale: records after the page was built again" 1 "$(records_of red AC-6-1)"

finish
