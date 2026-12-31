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
bad "a list" "JSON object" '[]'

# off <name> <word> <keys>: the keys, laid over a sheet in the right form, break the form.
off() {
  printf '%s' "$3" | write_task
  run_page
  refused "AC-64-14: $1" "$2"
}
off "a title that is no text" "title" '{"title": 5}'
for key in kind title request why how what test; do
  off "no $key" "\`$key\`" "{\"$key\": null}"
done
off "an unknown key of the sheet" "parts" '{"parts": []}'
off "a section that is no object" "\`why\`" '{"why": "because"}'
off "an unknown key of a section" "\`path\`" '{"why": {"path": ["a", "b"]}}'
off "a section why without a source" "from" '{"why": {"from": null}}'
off "a section how without a source" "from" '{"how": {"from": null}}'
off "a source of the section what" "from" '{"what": {"from": "PRD"}}'
off "a section test without the list of what is not tested" "untested" '{"test": {"untested": null}}'
off "a summary that is no list" "summary" '{"how": {"summary": "One sentence."}}'
off "a sentence that is no text" "summary" '{"how": {"summary": [3]}}'
off "an empty sentence" "summary" '{"how": {"summary": [" "]}}'
off "a path that is no list" "path" '{"how": {"path": "a, b"}}'
off "conditions that are no texts" "all" '{"what": {"all": [{"text": "x"}]}}'
off "details that are no list" "details" '{"why": {"details": {}}}'

# part <name> <word> <part>...: the details of the section how hold the parts, and one breaks the form.
part() {
  off "$1" "$2" "{\"how\": {\"details\": [$3]}}"
}
part "an ID in a cell" "id" '{"table": "T", "columns": ["a", "b"], "rows": [["x", {"text": "y", "id": "AC-1"}]]}'
part "a part without a kind" "\`how\`, part 1" '{"note": "n"}'
part "a part of two kinds" "\`how\`, part 2" '{"steps": "S", "items": ["x"]}, {"table": "T", "output": "O", "columns": ["a", "b"], "rows": []}'
part "a row with too few cells" "row 2" '{"table": "T", "columns": ["a", "b"], "rows": [["x", "y"], ["x"]]}'
part "an unknown key of a cell" "colour" '{"table": "T", "columns": ["a", "b"], "rows": [["x", {"text": "y", "colour": "red"}]]}'
part "an output without a text" "after" '{"output": "O"}'
part "an unknown change of a step" "change" '{"steps": "S", "items": [{"text": "x", "change": "new"}]}'
part "a step without a text" "text" '{"steps": "S", "items": [{"note": "n"}]}'

finish
