#!/usr/bin/env bash
# AC-5 of spec-page: a spec file without an AC gives no page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_cart empty
run_page
if [ "$page_code" -ne 0 ]; then pass; else fail "AC-5: exit code 0"; fi
assert_contains "AC-5: the reason" "$page_out" "no AC"
assert_eq "AC-5: no page" "" "$(find . -name '*.html')"

spec="specs/none/spec.md"
run_page
if [ "$page_code" -ne 0 ]; then pass; else fail "AC-5: exit code 0 without a file"; fi
assert_contains "AC-5: the missing file" "$page_out" "specs/none/spec.md"

finish
