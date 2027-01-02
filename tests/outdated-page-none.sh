#!/usr/bin/env bash
# AC-119-9 of specs/outdated-tests/spec.md: for a spec file without an outdated
# record, the page says in one open line that no existing test changes, and
# holds no folded part for outdated records.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/outdated.sh"

# assert_none <name>: the line is open, and there is no list.
assert_none() {
  assert_eq "AC-119-9: $1: exit code" 0 "$page_code"
  assert_eq "AC-119-9: $1: the number of lines" 1 "$(count_of outdated-line)"
  assert_eq "AC-119-9: $1: the line is open" "no" "$(folded outdated-line)"
  assert_eq "AC-119-9: $1: the line" "No existing test changes." "$(shown outdated-line)"
  assert_eq "AC-119-9: $1: the number of lists" 0 "$(count_of outdated-list)"
  assert_eq "AC-119-9: $1: the number of rows" 0 "$(count_of outdated-row-1)"
}

# The project has a last commit and no outdated record.
new_page none
add_test 1 tests/one.test.sh
commit_all "first task"
reset_records
run_page
assert_none "no sheet"
in_order "AC-119-9: no sheet: the place" "$(shown_open)" "ACs and BCs of cart" "No existing test changes." "Full text of the ACs and BCs"

write_task <<'JSON'
{}
JSON
run_page
assert_none "a sheet"
assert_contains "AC-119-9: a sheet: the line is in the section" "$(shown_open test)" "No existing test changes."

# The project is in no Git repository, so it can have no outdated record.
new_page no-repository
run_page
assert_none "no repository"

# After the only record is gone with record.sh reset, the page says so again.
new_page reset
add_test 1 tests/one.test.sh
commit_all "first task"
reset_records
outdated rewrite tests/one.test.sh 'a note'
run_page
assert_eq "a record: the number of lists" 1 "$(count_of outdated-list)"
reset_records
run_page
assert_none "after record.sh reset"

run_page --lang ja
assert_eq "AC-119-9: a page in Japanese: the line" "既存のテストは変更しない。" "$(shown outdated-line)"

finish
