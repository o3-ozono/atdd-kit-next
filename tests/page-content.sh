#!/usr/bin/env bash
# AC-1 of spec-page: the page holds the full text of the ACs and the BCs of the task, and of nothing else.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# Nothing stood before the task, so every AC and BC is of the task.
new_page all
run_page
assert_eq "AC-1: exit code" "0" "$page_code"
assert_file "AC-1: the page" "$html_file"
all="$(shown)"
for part in "AC-1" "WHEN step 1 runs, the system SHALL show 1." "unit" \
  "AC-2" "The system SHALL show the total in a size that is easy to read." \
  "No test can decide whether the size is easy to read." \
  "Open the cart on a phone and read the total." \
  "BC-1" "add an item to the cart" "the quantity is 1 or more." "the total grows by the price." \
  "no quantity is above the stock." "examples"; do
  assert_contains "AC-1: the page" "$all" "$part"
done
assert_contains "AC-1: the full text of the AC" "$(shown full-ac-1)" "WHEN step 1 runs"
assert_contains "AC-1: the full text of the BC" "$(shown full-bc-1)" "the total grows by the price."
assert_not_contains "AC-1: no definition" "$all" "A price is an amount in yen."

# In a second task, the page holds the ACs of that task only.
second_task
run_page
assert_eq "AC-1: exit code in a second task" "0" "$page_code"
all="$(shown)"
assert_contains "AC-1: a changed AC" "$all" "WHEN step 1 ends, the system SHALL show 1."
assert_contains "AC-1: an added AC" "$all" "WHEN step 3 runs, the system SHALL show 3."
assert_not_contains "AC-1: an AC that stood" "$all" "WHEN step 4 runs"
assert_not_contains "AC-1: an AC without a test that stood" "$all" "easy to read"
assert_not_contains "AC-1: a BC that stood" "$all" "the total grows by the price."
assert_not_contains "AC-1: no definition in a second task" "$all" "A price is an amount in yen."

finish
