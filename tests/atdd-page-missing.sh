#!/usr/bin/env bash
# AC-6-1 of specs/completion-check/spec.md: while the settings ask for a page
# and the spec file has none, record.sh records nothing for an AC or a BC and
# prints a command line that builds the page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

for value in local artifact; do
  new_cart "missing-$value"
  page_setting "spec_language: en" "spec_page: $value"
  add_id AC-6-1 1
  add_id BC-6-1 2
  reset_records
  add_id_test AC-6-1 1 tests/one.test.sh
  add_id_test BC-6-1 2 tests/two.test.sh
  red_id AC-6-1 tests/one.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "$value: record.sh recorded an AC without a page"
  assert_contains "$value: the message" "$red_out" "no page"
  assert_contains "$value: nothing recorded" "$red_out" "Nothing was recorded"
  assert_eq "$value: records of the AC" 0 "$(records_of red AC-6-1)"
  red_id BC-6-1 tests/two.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "$value: record.sh recorded a BC without a page"
  assert_eq "$value: records of the BC" 0 "$(records_of red BC-6-1)"

  # The printed command line builds a page, and the record then succeeds.
  line="$(printf '%s\n' "$red_out" | grep 'page\.py' | head -n 1)"
  [ -n "$line" ] && pass || fail "$value: the output has no command line with page.py"
  sh -c "$line" >/dev/null 2>&1
  assert_eq "$value: the command line ran" 0 "$?"
  red_id AC-6-1 tests/one.test.sh
  assert_eq "$value: exit code after the page was built" 0 "$red_code"
  assert_eq "$value: records after the page was built" 1 "$(records_of red AC-6-1)"
done

# The value can stand in quotes and before a comment.
for line in 'spec_page: "local"' "spec_page: 'artifact'" 'spec_page: local  # a file only' 'spec_page:   artifact'; do
  new_cart "form"
  page_setting "$line"
  add_id AC-6-1 1
  reset_records
  add_id_test AC-6-1 1 tests/one.test.sh
  red_id AC-6-1 tests/one.test.sh
  [ "$red_code" -ne 0 ] && pass || fail "form: record.sh recorded without a page under the setting '$line'"
  assert_eq "form: records under the setting '$line'" 0 "$(records_of red AC-6-1)"
  cd "$work" && rm -rf "$proj"
done

# held and change are refused in the same way as red.
new_reworded held
page_setting "spec_language: en" "spec_page: local"
held 1 tests/one.test.sh
[ "$held_code" -ne 0 ] && pass || fail "held: record.sh recorded without a page"
assert_contains "held: the message" "$held_out" "no page"
assert_eq "held: records" 0 "$(held_records 1)"

new_cart change
add_ac 1
reset_records
add_test 1 tests/one.test.sh
red 1 tests/one.test.sh
touch impl-1
printf '# one more line\n' >> tests/one.test.sh
page_setting "spec_language: en" "spec_page: local"
change_out="$(bash "$record" change "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' 2>&1)"
[ "$?" -ne 0 ] && pass || fail "change: record.sh recorded without a page"
assert_contains "change: the message" "$change_out" "no page"
assert_eq "change: records" 0 "$(records_of change AC-1)"

# With the Python command that the variable names, record.sh looks for the page.
new_cart named-python
page_setting "spec_language: en" "spec_page: local"
add_id AC-6-1 1
reset_records
add_id_test AC-6-1 1 tests/one.test.sh
export ATDD_KIT_PYTHON=python3
red_id AC-6-1 tests/one.test.sh
unset ATDD_KIT_PYTHON
[ "$red_code" -ne 0 ] && pass || fail "named-python: record.sh recorded without a page"
assert_eq "named-python: records" 0 "$(records_of red AC-6-1)"

finish
