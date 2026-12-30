#!/usr/bin/env bash
# AC-43-10, AC-43-11, AC-43-17, AC-43-19, and AC-76-4 of
# specs/upstream-skills/spec.md: for a task that changes a module boundary and
# holds no decision that is hard to reverse, the design-doc skill writes a Design Doc
# with its five items, and no ADR. The request names no issue, so the Design Doc
# goes into a folder of docs/issues/ with a short name.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/upstream.sh"
live_begin

shop_sample
commit_sample
# Question 1 is yes: a module boundary. Questions 2 and 3 are no.
run_upstream design-doc "Split receipt.py into two modules. pricing.py keeps total(items) and tax(price). A new module formatting.py gets a new function receipt(items) that returns the text of a receipt: one line 'name: price' for each item, and a last line 'total: sum'. formatting.py imports pricing.py, and pricing.py imports nothing from formatting.py. Nothing is stored, and nothing outside this repository calls these functions, so the split is easy to undo. There is one sensible way to do it, and no other option was considered. Nothing else is open."

if [ "$live_ran" -eq 1 ]; then
  doc="$(doc_of_sample)"
  if [ -z "$doc" ]; then
    fail "AC-43-10: no Design Doc in a folder of docs/issues/ (the files design-doc.md of the sample: $(found_in_sample design-doc.md))"
    fail "AC-43-11: no Design Doc whose items the test can read"
    fail "AC-43-17: no reply after a Design Doc was written"
    fail "AC-43-19: no Design Doc to compare the written files with"
    fail "AC-76-4: no Design Doc in a folder of docs/issues/ (the files design-doc.md of the sample: $(found_in_sample design-doc.md))"
  else
    assert_eq "AC-43-10: the ADRs of the sample" "" "$(numbered_of_sample)"
    assert_eq "AC-43-11: the level-2 headings of the Design Doc" "Background | Goals and non-goals | Design | Alternatives | Open points" "$(headings "$doc" 2)"
    top="$(awk '/^## Background$/ { exit } { print }' "$doc")"
    if printf '%s' "$top" | grep -qi 'working file' && printf '%s' "$top" | grep -qi 'delete' && printf '%s' "$top" | grep -qi 'commit'; then
      pass
    else
      fail "AC-43-11: the lines before ## Background do not say that the file is a working file to delete in the commit that completes the task"
    fi
    assert_contains "AC-43-17: the reply" "$report" "${doc#"$proj"/}"
    assert_eq "AC-43-17: the question marks in the reply" "0" "$(marks "$report")"
    assert_eq "AC-43-19: the files that the skill wrote" "?? ${doc#"$proj"/}" "$(written)"
    # AC-76-4: the request names no issue, so the folder has a short name.
    named_folder "${doc#"$proj"/}" 'design-doc[.]md' && pass || fail "AC-76-4: the Design Doc of a request that names no issue is ${doc#"$proj"/}"
  fi
fi

live_end
