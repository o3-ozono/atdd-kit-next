#!/usr/bin/env bash
# AC-111-7 of specs/spec-page/spec.md: a summary without a sentence or with more
# than 3 sentences is refused, and the page stays.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# summary <section> <n>: write a sheet whose section has n sentences in its summary.
summary() {
  python3 -c '
import json, sys
print(json.dumps({sys.argv[1]: {"summary": [f"Sentence {n}." for n in range(1, int(sys.argv[2]) + 1)]}}))
' "$1" "$2" | write_task
}

new_page summary
for section in why how what test; do
  for n in 1 3; do
    summary "$section" "$n"
    run_page
    assert_eq "AC-111-7: $section with $n: exit code" "0" "$page_code"
    assert_contains "AC-111-7: $section with $n: the last sentence" "$(shown_open "$section")" "Sentence $n."
  done
  built="$html_file"
  [ -f "$built" ] && cp "$built" page.before
  for n in 0 4; do
    summary "$section" "$n"
    run_page
    if [ "$page_code" -ne 0 ]; then pass; else fail "AC-111-7: $section with $n: exit code 0"; fi
    assert_eq "AC-111-7: $section with $n: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
    assert_contains "AC-111-7: $section with $n: the section" "$page_out" "\`$section\`"
    assert_contains "AC-111-7: $section with $n: the limit" "$page_out" "1 to 3 sentences"
    if cmp -s page.before "$built"; then pass; else fail "AC-111-7: $section with $n: the page changed"; fi
  done
done

finish
