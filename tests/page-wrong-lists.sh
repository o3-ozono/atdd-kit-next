#!/usr/bin/env bash
# AC-27 of spec-page: a wrong list of ACs under a BC is refused.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page lists
run_page
kept="$html_file"
before="$(cat "$kept")"
cp "$spec" spec.first

# refused <name> <reason> <line>...: page.py refuses the spec file with these lines.
refused() {
  name="$1"
  reason="$2"
  shift 2
  cp spec.first "$spec"
  list_acs "$@"
  run_page
  if [ "$page_code" -ne 0 ]; then pass; else fail "AC-27: $name: exit code 0"; fi
  assert_contains "AC-27: $name: the BC" "$page_out" "BC-1"
  assert_contains "AC-27: $name: the reason" "$page_out" "$reason"
  assert_eq "AC-27: $name: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
  assert_eq "AC-27: $name: the page stays" "$before" "$(cat "$kept")"
}

refused "a range" "AC-1 to AC-2" "ACs in range: AC-1 to AC-2"
refused "no comma" "AC-1 AC-2" "ACs in range: AC-1 AC-2"
refused "nothing" "ACs in range:" "ACs in range:"
refused "a BC" "BC-1" "ACs out of range: BC-1"
refused "an unknown AC" "AC-9" "ACs in range: AC-1, AC-9"
refused "twice in one line" "AC-1" "ACs in range: AC-1, AC-1"
refused "in both lines" "AC-2" "ACs in range: AC-1, AC-2" "ACs out of range: AC-2"

# The second BC lists an AC of the first one.
cp spec.first "$spec"
list_acs "ACs in range: AC-1"
add_bc 2
list_acs "ACs in range: AC-2, AC-1"
run_page
if [ "$page_code" -ne 0 ]; then pass; else fail "AC-27: under two BCs: exit code 0"; fi
assert_contains "AC-27: under two BCs: the BC" "$page_out" "BC-2"
assert_contains "AC-27: under two BCs: the AC" "$page_out" "AC-1"
assert_eq "AC-27: under two BCs: the page stays" "$before" "$(cat "$kept")"

# A correct list is accepted.
cp spec.first "$spec"
list_acs "ACs in range: AC-1,AC-2"
run_page
assert_eq "AC-27: a correct list" "0" "$page_code"

finish
