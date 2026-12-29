#!/usr/bin/env bash
# AC-64-14 of spec-page: a sheet that breaks the form is refused, and the page stays.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# refused <name> <word>: the last run failed with one line from page.py that
# holds the word, and the page is the one from before the run.
refused() {
  if [ "$page_code" -ne 0 ]; then pass; else fail "$1: exit code 0"; fi
  assert_eq "$1: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
  assert_contains "$1: the line" "$page_out" "page.py: "
  assert_contains "$1: what is wrong" "$page_out" "$2"
  if cmp -s page.before "$built"; then pass; else fail "$1: the page changed"; fi
}

# keep_page: build the page without a sheet and keep a copy of it.
keep_page() {
  rm -f "$sheet_file"
  run_page
  built="$html_file"
  cp "$built" page.before
}

new_page wrong
keep_page

# bad <name> <word> <sheet>: the sheet breaks the form.
bad() {
  printf '%s' "$3" | write_sheet
  run_page
  refused "AC-64-14: $1" "$2"
}
bad "no JSON" "JSON" '{ broken'
bad "an ID in a cell" "id" '{"parts": [{"table": "T", "columns": ["a", "b"], "rows": [["x", {"text": "y", "id": "AC-1"}]]}]}'
bad "a list" "JSON object" '[]'
bad "a title that is no text" "title" '{"title": 5}'
bad "parts that are no list" "parts" '{"parts": {}}'
bad "a part without a kind" "part 1" '{"parts": [{"note": "n"}]}'
bad "a part of two kinds" "part 2" '{"parts": [{"steps": "S", "items": ["x"]}, {"table": "T", "output": "O", "columns": ["a", "b"], "rows": []}]}'
bad "a row with too few cells" "row 2" '{"parts": [{"table": "T", "columns": ["a", "b"], "rows": [["x", "y"], ["x"]]}]}'
bad "an unknown key of a cell" "colour" '{"parts": [{"table": "T", "columns": ["a", "b"], "rows": [["x", {"text": "y", "colour": "red"}]]}]}'
bad "an output without a text" "after" '{"parts": [{"output": "O"}]}'
bad "an unknown change of a step" "change" '{"parts": [{"steps": "S", "items": [{"text": "x", "change": "new"}]}]}'
bad "a step without a text" "text" '{"parts": [{"steps": "S", "items": [{"note": "n"}]}]}'
bad "an unknown key of the sheet" "sections" '{"parts": [], "sections": []}'

finish
