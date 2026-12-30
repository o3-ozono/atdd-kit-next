#!/usr/bin/env bash
# AC-43-12, AC-43-14, AC-43-16, AC-76-3, and BC-43-1 of
# specs/upstream-skills/spec.md: for a task with a decision that is hard to
# reverse, the design-doc skill writes a Design Doc and one ADR, in the language of
# the settings. The first ADR of a project is docs/adr/0001-<short-title>.md.
# The request names issue 7, so the Design Doc is docs/issues/7/design-doc.md.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
printf 'spec_language: ja\nspec_page: none\npbt_library: none\n' > .atdd-kit/config.yml
commit_sample
# Questions 1 and 2 are yes: a stored data shape that is hard to change later.
run_upstream design-doc "This task is issue #7 of the repository. Start saving each receipt to the file receipts.jsonl, one JSON object in each line, with the keys items (a list of [name, price] pairs) and total (an integer). A new module storage.py gets save(items, path), which adds one line to the file. Shops will keep these files for years, and other programs will read them, so the format of a line is hard to change later. That format is the one decision of the task that is hard to reverse. We chose JSON Lines over CSV, because a list of items does not fit in one row of a CSV file. Nothing else is open."

if [ "$live_ran" -eq 1 ]; then
  doc="$(doc_of_sample)"
  adrs="$(ls "$proj"/docs/adr/[0-9]*-*.md 2>/dev/null)"
  [ -n "$doc" ] && pass || fail "AC-43-12: no Design Doc in a folder of docs/issues/"
  # AC-76-3: the Design Doc is in the folder of the issue that the request names.
  assert_eq "AC-76-3: the files design-doc.md of the sample" "docs/issues/7/design-doc.md" "$(found_in_sample design-doc.md)"
  assert_eq "AC-43-12: the number of ADRs in docs/adr/" "1" "$(printf '%s' "$adrs" | grep -c .)"
  # BC-43-1: the new ADR is in the ADR folder, which is docs/adr/ in a project without ADRs.
  assert_eq "BC-43-1: the numbered Markdown files of the sample" "$adrs" "$(numbered_of_sample)"
  if [ -n "$doc" ] && [ "$(printf '%s' "$adrs" | grep -c .)" -eq 1 ]; then
    name="$(basename "$adrs")"
    # BC-43-1: the first number is 1, with four digits.
    case "$name" in
      0001-*.md) pass ;;
      *) fail "BC-43-1: the first ADR of a project has the name $name" ;;
    esac
    grep -qF "$name" "$doc" && pass || fail "AC-43-12: the Design Doc does not give the file name $name"
    assert_eq "AC-43-14: the number of level-1 headings of the ADR" "1" "$(grep -c '^# ' "$adrs")"
    assert_eq "AC-43-14: the level-2 headings of the ADR" "Status | Context | Decision | Consequences" "$(headings "$adrs" 2)"
    japanese "$(section "$doc" "Design")" && pass || fail "AC-43-16: the item Design of the Design Doc holds no Japanese sentence"
    japanese "$(section "$adrs" "Decision")" && pass || fail "AC-43-16: the item Decision of the ADR holds no Japanese sentence"
  else
    fail "BC-43-1: no single ADR whose name the test can read"
    fail "AC-43-14: no single ADR whose headings the test can read"
    fail "AC-43-16: no Design Doc and single ADR whose language the test can read"
  fi
fi

live_end
