#!/usr/bin/env bash
# BC-1 of spec-page: each AC stands in exactly one frame, for every way to list the ACs.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# one_frame <name>: each AC and BC of the spec file has one row, inside one frame.
one_frame() {
  assert_eq "BC-1: $1: exit code" "0" "$page_code"
  for id in $(sed -n 's/^### \([AB]C-[0-9]*\).*/\1/p' "$spec"); do
    anchor="$(printf '%s' "$id" | tr 'ABC' 'abc')"
    assert_eq "BC-1: $1: rows of $id" "1" "$(python3 "$page_text" count "$html_file" "$anchor" 2>&1)"
    assert_eq "BC-1: $1: frames of $id" "1" "$(frame_of "$anchor" | wc -w | tr -d ' ')"
  done
}

# lists <name> <lines of BC-1> <lines of BC-2>: build the page of six ACs with these lists.
lists() {
  new_page "$1"
  for n in 3 4 5 6; do add_ac "$n"; done
  [ -z "$2" ] || python3 - "$spec" "$2" <<'PY'
import sys
path, lines = sys.argv[1:]
s = open(path, encoding="utf-8").read()
s = s.replace("Check: examples\n", "Check: examples\n" + lines + "\n", 1)
open(path, "w", encoding="utf-8").write(s)
PY
  add_bc 2
  [ -z "$3" ] || list_acs "$3"
  run_page
  one_frame "$1"
}

lists nothing "" ""
lists one-in "ACs in range: AC-1" ""
lists one-out "" "ACs out of range: AC-6"
lists mixed "ACs in range: AC-1, AC-4
ACs out of range: AC-2" "ACs in range: AC-5"
lists all-in "ACs in range: AC-6, AC-5, AC-4, AC-3, AC-2, AC-1" ""
lists all-out "ACs out of range: AC-1, AC-2, AC-3" "ACs out of range: AC-4, AC-5, AC-6"

# The same holds in another language.
reset_records
run_page --lang ja
one_frame "in another language"

finish
