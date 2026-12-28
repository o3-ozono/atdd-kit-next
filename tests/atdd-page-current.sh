#!/usr/bin/env bash
# A regression test for the page that record.sh looks for
# (specs/completion-check/spec.md): while the settings ask for a page and the
# page is current, record.sh records or refuses under its usual conditions.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart current
page_setting "spec_language: en" "spec_page: artifact"
add_ac 1
add_ac 2
reset_records
build_page
add_test 1 tests/one.test.sh
red_id AC-1 tests/one.test.sh
assert_eq "current: exit code of a failing test" 0 "$red_code"
assert_eq "current: records of a failing test" 1 "$(records_of red AC-1)"

# A test that passes already is refused as usual, with the usual message.
touch impl-2
add_test 2 tests/two.test.sh
red_id AC-2 tests/two.test.sh
[ "$red_code" -ne 0 ] && pass || fail "current: record.sh recorded a test that passes as red"
assert_contains "current: the usual message" "$red_out" "not red"
assert_not_contains "current: no message about the page" "$red_out" "page"
assert_eq "current: records of a passing test" 0 "$(records_of red AC-2)"

finish
