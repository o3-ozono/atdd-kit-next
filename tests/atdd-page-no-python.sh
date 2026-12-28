#!/usr/bin/env bash
# A regression test for the page that record.sh looks for
# (specs/completion-check/spec.md): while the settings ask for a page and
# Python 3 is missing, record.sh records or refuses under its usual conditions
# and looks for no page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

new_cart no-python
page_setting "spec_language: en" "spec_page: local"
add_ac 1
add_ac 2
reset_records
add_test 1 tests/one.test.sh
export ATDD_KIT_PYTHON=no-such-python-command
red_id AC-1 tests/one.test.sh
assert_eq "no-python: exit code of a failing test" 0 "$red_code"
assert_eq "no-python: records of a failing test" 1 "$(records_of red AC-1)"
touch impl-2
add_test 2 tests/two.test.sh
red_id AC-2 tests/two.test.sh
[ "$red_code" -ne 0 ] && pass || fail "no-python: record.sh recorded a test that passes as red"
assert_contains "no-python: the usual message" "$red_out" "not red"
unset ATDD_KIT_PYTHON

finish
