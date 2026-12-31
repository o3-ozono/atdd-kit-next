#!/usr/bin/env bash
# AC-64-16 of spec-page: a section with more than 2 parts in its details is refused, and the page stays.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# details_with <section> <n>: write a sheet whose section has n parts in its details.
details_with() {
  python3 -c '
import json, sys
parts = [{"steps": f"Part {n}", "items": [f"Step of part {n}"]} for n in range(1, int(sys.argv[2]) + 1)]
print(json.dumps({sys.argv[1]: {"details": parts}}))
' "$1" "$2" | write_task
}

new_page many
for section in why how what test; do
  details_with "$section" 2
  run_page
  assert_eq "AC-64-16: 2 parts in $section: exit code" "0" "$page_code"
  assert_contains "AC-64-16: 2 parts in $section: the second part" "$(shown "$section-part-2")" "Step of part 2"
  built="$html_file"
  [ -f "$built" ] && cp "$built" page.before

  for n in 3 7; do
    details_with "$section" "$n"
    run_page
    if [ "$page_code" -ne 0 ]; then pass; else fail "AC-64-16: $n parts in $section: exit code 0"; fi
    assert_eq "AC-64-16: $n parts in $section: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
    assert_contains "AC-64-16: $n parts in $section: the section" "$page_out" "\`$section\`"
    assert_contains "AC-64-16: $n parts in $section: the limit" "$page_out" "more than 2 parts"
    if cmp -s page.before "$built"; then pass; else fail "AC-64-16: $n parts in $section: the page changed"; fi
  done
done

finish
