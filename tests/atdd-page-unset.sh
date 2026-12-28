#!/usr/bin/env bash
# A regression test for the page that record.sh looks for
# (specs/completion-check/spec.md): while the settings ask for no page,
# record.sh records or refuses under its usual conditions and looks for no page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# usual <case> [line of the settings file]...
usual() {
  name="$1"
  shift
  new_cart "$name"
  page_setting "$@"
  add_ac 1
  add_ac 2
  reset_records
  add_test 1 tests/one.test.sh
  red_id AC-1 tests/one.test.sh
  assert_eq "$name: exit code of a failing test" 0 "$red_code"
  assert_eq "$name: records of a failing test" 1 "$(records_of red AC-1)"
  touch impl-2
  add_test 2 tests/two.test.sh
  red_id AC-2 tests/two.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "$name: record.sh recorded a test that passes as red"
  assert_contains "$name: the usual message" "$red_out" "not red"
  assert_no_file "$name: no page was built" .atdd-kit/page/specs__cart__spec.html
}

usual none "spec_language: en" "spec_page: none"
usual no-key "spec_language: en"
usual no-file
usual other-value "spec_page: web"
usual commented "# spec_page: local"

finish
