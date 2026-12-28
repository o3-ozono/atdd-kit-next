#!/usr/bin/env bash
# AC-21 of spec-page: the condition and the response of an AC are two parts around its ID and state.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# ears <n> <sentence>: add an AC with this sentence.
ears() { printf '\n### AC-%s\n%s\n\nLayer: unit\n' "$1" "$2" >> "$spec"; }

new_cart parts
ears 1 "WHEN step 1 runs, the system SHALL show 1."
ears 2 "IF the user adds a, b, or c, THEN the system SHALL refuse it."
ears 3 "WHILE the cart is open, WHEN the user pays, the system SHALL close the cart, and SHALL say so."
ears 4 "WHERE a printer is there, the system SHALL print the total."
ears 5 "WHEN ユーザーが商品を追加する、システムは SHALL 合計を表示する。"
run_page
assert_eq "AC-21: exit code" "0" "$page_code"
in_order "AC-21: WHEN" "$(shown ac-1)" "WHEN step 1 runs" "AC-1" "the system SHALL show 1."
in_order "AC-21: IF" "$(shown ac-2)" "IF the user adds a, b, or c" "AC-2" "the system SHALL refuse it."
in_order "AC-21: WHILE and WHEN" "$(shown ac-3)" "WHILE the cart is open, WHEN the user pays" "AC-3" \
  "the system SHALL close the cart, and SHALL say so."
in_order "AC-21: WHERE" "$(shown ac-4)" "WHERE a printer is there" "AC-4" "the system SHALL print the total."
in_order "AC-21: Japanese" "$(shown ac-5)" "WHEN ユーザーが商品を追加する" "AC-5" "システムは SHALL 合計を表示する。"

# between <anchor> <condition> <response>: what the row shows between the two parts.
between() {
  row="$(shown "$1")"
  row="${row#*"$2"}"
  printf '%s\n' "${row%%"$3"*}"
}
assert_eq "AC-21: an AC without a mark has its ID between the parts" "AC-1" "$(between ac-1 "WHEN step 1 runs" "the system SHALL show 1." | tr -d ' ')"

# The second task adds an AC without a test. Both marks stand between its parts.
commit_all "first task"
printf '\n### AC-6\nWHEN the user prints, the system SHALL use a font that is easy to read.\n\nNot verified: Nobody can measure it.\nSteps: Print a receipt and read it.\n' >> "$spec"
reset_records
run_page
in_order "AC-21: the marks" "$(between ac-6 "WHEN the user prints" "the system SHALL use a font")" "AC-6" "This task" "No test"
assert_eq "AC-21: an AC that stays has its ID only" "AC-1" "$(between ac-1 "WHEN step 1 runs" "the system SHALL show 1." | tr -d ' ')"

finish
