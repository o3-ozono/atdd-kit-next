#!/usr/bin/env bash
# AC-119-8 of specs/outdated-tests/spec.md: the page shows, in the place for
# outdated records, one open line with the number of tests that are rewritten and
# the number that are removed, and a folded row for each outdated record.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"
. "$root/tests/helpers/outdated.sh"

# three_records <name>: a page project whose last commit holds three tests, and
# a task that rewrites two of them and removes one.
three_records() {
  new_page "$1"
  add_test 1 tests/one.test.sh
  add_test 2 tests/two.test.sh
  add_guard_test total tests/total.test.sh
  commit_all "first task"
  reset_records
  outdated rewrite tests/one.test.sh 'expects 1, and the task shows `1 with tax`'
  outdated remove tests/total.test.sh 'checks the total <b>without</b> tax & more'
  outdated rewrite tests/two.test.sh 'expects 2, and the task shows 3'
}

# assert_list <name>: the line is open, and the three rows are folded.
assert_list() {
  assert_eq "AC-119-8: $1: the number of lines" 1 "$(count_of outdated-line)"
  assert_eq "AC-119-8: $1: the line is open" "no" "$(folded outdated-line)"
  assert_eq "AC-119-8: $1: the line" "Existing tests that change: 2 to rewrite, 1 to remove" "$(shown outdated-line)"
  assert_eq "AC-119-8: $1: the number of lists" 1 "$(count_of outdated-list)"
  for n in 1 2 3; do
    assert_eq "AC-119-8: $1: row $n is folded" "yes" "$(folded "outdated-row-$n")"
  done
  assert_eq "AC-119-8: $1: no fourth row" 0 "$(count_of outdated-row-4)"
  assert_eq "AC-119-8: $1: row 1" 'tests/one.test.sh Rewrite expects 1, and the task shows 1 with tax' "$(shown outdated-row-1)"
  assert_eq "AC-119-8: $1: row 2" 'tests/total.test.sh Remove checks the total <b>without</b> tax & more' "$(shown outdated-row-2)"
  assert_eq "AC-119-8: $1: row 3" 'tests/two.test.sh Rewrite expects 2, and the task shows 3' "$(shown outdated-row-3)"
  assert_not_contains "AC-119-8: $1: the open text holds no note" "$(shown_open)" "the task shows 3"
}

# Without a sheet, the place is right below the heading that names the feature.
three_records no-sheet
run_page
assert_eq "no sheet: exit code" 0 "$page_code"
assert_list "no sheet"
in_order "AC-119-8: no sheet: the place" "$(shown_open)" "ACs and BCs of cart" "Existing tests that change: 2 to rewrite, 1 to remove" "Full text of the ACs and BCs"
assert_not_contains "AC-119-8: no sheet: the line is outside the full text" "$(shown full)" "Existing tests that change"

# With a sheet, the place is the section "How it is tested".
three_records sheet
write_task <<'JSON'
{}
JSON
run_page
assert_eq "a sheet: exit code" 0 "$page_code"
assert_list "a sheet"
assert_contains "AC-119-8: a sheet: the line is in the section" "$(shown_open test)" "Existing tests that change: 2 to rewrite, 1 to remove"
assert_contains "AC-119-8: a sheet: the rows are in the section" "$(shown test)" "tests/total.test.sh Remove"
for other in why how what; do
  assert_not_contains "AC-119-8: a sheet: the section $other holds no line" "$(shown "$other")" "Existing tests that change"
done

# One record, and a page in Japanese.
new_page japanese
add_test 1 tests/one.test.sh
commit_all "first task"
reset_records
outdated remove tests/one.test.sh '1 を期待している。この変更で不要になる。'
run_page --lang ja
assert_eq "AC-119-8: a page in Japanese: the line" "変更する既存のテスト: 書き換え 0 件、削除 1 件" "$(shown outdated-line)"
assert_eq "AC-119-8: a page in Japanese: row 1" "tests/one.test.sh 削除する 1 を期待している。この変更で不要になる。" "$(shown outdated-row-1)"

finish
