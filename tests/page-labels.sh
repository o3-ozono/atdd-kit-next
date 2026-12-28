#!/usr/bin/env bash
# AC-8 of spec-page: a language without labels gets the English labels as untranslated sentences.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

new_page labels
run_page --lang fr
assert_eq "AC-8: exit code" "0" "$page_code"
assert_contains "AC-8: the English label" "$(shown)" "Expected behavior"
assert_contains "AC-8: the list" "$page_out" "untranslated: Expected behavior"
assert_eq "AC-8: the entry" "[]" "$(entry "Expected behavior")"
translate "Expected behavior" "Comportement attendu"
run_page --lang fr
assert_contains "AC-8: the translated label" "$(shown)" "Comportement attendu"
assert_not_contains "AC-8: the label is not listed again" "$page_out" "untranslated: Expected behavior"

# The languages of the plugin have every label.
printf 'spec_language: ja\n' > .atdd-kit/config.yml
run_page --lang ja
assert_contains "AC-8: a Japanese label" "$(shown)" "期待する動作"
assert_not_contains "AC-8: every Japanese label is there" "$page_out" "untranslated"

finish
