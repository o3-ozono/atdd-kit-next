#!/usr/bin/env bash
# page.py answers a wrong input with one sentence that names the problem.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# one_sentence <name>: the last run failed with one line from page.py.
one_sentence() {
  if [ "$page_code" -ne 0 ]; then pass; else fail "$1: exit code 0"; fi
  assert_eq "$1: one line" "1" "$(printf '%s\n' "$page_out" | wc -l | tr -d ' ')"
  assert_contains "$1: the line" "$page_out" "page.py: "
}

new_page messages
reset_records

run_page --lang ja
printf '{ broken' > "$words_file"
run_page --lang ja
one_sentence "a broken translation file"
printf '[]' > .atdd-kit/page/specs__cart__spec.ja.json
run_page --lang ja
one_sentence "a translation file with a list"
assert_eq "the translation file stays" "[]" "$(cat .atdd-kit/page/specs__cart__spec.ja.json)"

run_page --lang '../ja'
one_sentence "a bad language"

finish
