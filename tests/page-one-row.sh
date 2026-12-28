#!/usr/bin/env bash
# BC-1 of spec-page: one row for each AC and BC, no state of check.sh, and no other file changes.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# The labels that the page had for the states of check.sh.
states="Verified in this task|Verified in an earlier task|Check by hand|Failed|No red record"

# one_row <name>: every AC and BC of the spec file has one row, and no row has a state.
one_row() {
  for id in $(sed -n 's/^### \([AB]C-[0-9]*\).*/\1/p' "$spec"); do
    anchor="$(printf '%s' "$id" | tr 'ABC' 'abc')"
    assert_eq "BC-1: $1: rows of $id" "1" "$(python3 "$page_text" count "$html_file" "$anchor" 2>&1)"
    assert_eq "BC-1: $1: states of $id" "0" "$(shown "$anchor" | grep -oE "$states" | wc -l | tr -d ' ')"
  done
}

# sources: the hashes of everything that page.py reads and must not change.
sources() { find specs .atdd-kit/run .atdd-kit/config.yml -type f 2>/dev/null | sort | xargs shasum; }

new_page many
for n in 3 4 5 6 7 8 9 10 11; do add_ac "$n"; done
printf '\n### BC-2 empty the cart\n- Postcondition: the total is 0.\n\nNot verified: No test covers it.\n' >> "$spec"
reset_records
before="$(sources)"
run_page
assert_eq "BC-1: exit code" "0" "$page_code"
one_row "before a record"
assert_eq "BC-1: the sources before a record" "$before" "$(sources)"

# A record of red and a passing check change neither the rows nor the sources.
add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch impl-3
run_check "$spec" --all 'true'
before="$(sources)"
run_page
assert_eq "BC-1: exit code after a record" "0" "$page_code"
one_row "after a record"
assert_eq "BC-1: the sources after a record" "$before" "$(sources)"

# The smallest spec file, with a heading in a code block that is not an AC.
new_cart small
add_ac 1
printf '\n```\n### AC-2\n```\n' >> "$spec"
run_page
assert_eq "BC-1: one AC" "1" "$(python3 "$page_text" count "$html_file" ac-1 2>&1)"
assert_eq "BC-1: a heading in a code block" "0" "$(python3 "$page_text" count "$html_file" ac-2 2>&1)"

finish
