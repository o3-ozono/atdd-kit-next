#!/usr/bin/env bash
# AC-25 of spec-page: the top of the page links to the ACs and BCs of the task.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# The first task ends with a commit. The second task changes AC-1 and adds AC-3.
# AC-2, AC-4, and BC-1 stay.
second_task() {
  add_ac 4
  commit_all "first task"
  sed 's/step 1 runs/step 1 ends/' "$spec" > spec.new && mv spec.new "$spec"
  add_ac 3
  reset_records
}

new_page links
second_task
sed 's/1 or more/2 or more/' "$spec" > spec.new && mv spec.new "$spec"
run_page
assert_eq "AC-25: exit code" "0" "$page_code"
assert_eq "AC-25: the links" "#ac-1 #ac-3 #bc-1" "$(links_in task)"
first_row="$(grep -bo 'id="[ab]c-[0-9]*"' "$html_file" | head -n 1 | cut -d: -f1)"
at="$(grep -bo 'id="task"' "$html_file" | head -n 1 | cut -d: -f1)"
if [ "${at:-999999999}" -lt "${first_row:-0}" ]; then pass; else fail "AC-25: the links are not above the rows"; fi

finish
