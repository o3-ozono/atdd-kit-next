#!/usr/bin/env bash
# BC-1 of spec-page: the full text of each AC and BC of the task and each sentence of a summary are on the page once, the counts add up, the page has no state of check.sh, and no other file changes.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/page.sh"

# The labels that the page had for the states of check.sh.
states="Verified in this task|Verified in an earlier task|Check by hand|Failed|No red record"

# number <anchor>: the number at the end of the text of an element.
number() { shown "$1" | grep -oE '[0-9]+$'; }

# once <name> <ID>...: the IDs are the ACs and the BCs of the task. The page
# holds the full text of each of them once and of no other AC or BC, no full
# text has a state, and the counts add up to the ACs and BCs of the spec file.
once() {
  once_name="$1"
  shift
  total=0
  for id in $(sed -n 's/^### \([AB]C-[0-9-]*\).*/\1/p' "$spec"); do
    total=$((total + 1))
    anchor="full-$(printf '%s' "$id" | tr 'ABC' 'abc')"
    case " $* " in *" $id "*) want=1 ;; *) want=0 ;; esac
    assert_eq "BC-1: $once_name: full texts of $id" "$want" "$(count_of "$anchor")"
    assert_eq "BC-1: $once_name: states of $id" "0" "$(shown "$anchor" | grep -oE "$states" | wc -l | tr -d ' ')"
  done
  sum=$(($(number count-added) + $(number count-changed) + $(number count-unchanged)))
  assert_eq "BC-1: $once_name: the counts add up" "$total" "$sum"
}

# told: each sentence of a summary of the sheet is on the page once, outside
# every folded part.
told() {
  python3 -c '
import json, sys
with open(sys.argv[1], encoding="utf-8") as f:
    sheet = json.load(f)
for section in ("why", "how", "what", "test"):
    print("\n".join(sheet[section]["summary"]))
' "$sheet_file" > sentences
  assert_eq "BC-1: $1: the number of sentences" "$2" "$(wc -l < sentences | tr -d ' ')"
  while IFS= read -r sentence; do
    assert_eq "BC-1: $1: on the page: $sentence" "1" "$(shown | grep -oF "$sentence" | wc -l | tr -d ' ')"
    assert_eq "BC-1: $1: open: $sentence" "1" "$(shown_open | grep -oF "$sentence" | wc -l | tr -d ' ')"
  done < sentences
}

# sources: the hashes of everything that page.py reads and must not change.
sources() { find specs .atdd-kit/run .atdd-kit/config.yml "$sheet_file" -type f 2>/dev/null | sort | xargs shasum; }

new_page many
for n in 3 4 5 6 7 8 9 10 11; do add_ac "$n"; done
printf '\n### BC-2 empty the cart\n- Postcondition: the total is 0.\n\nNot verified: No test covers it.\n' >> "$spec"
reset_records
task="AC-1 AC-2 AC-3 AC-4 AC-5 AC-6 AC-7 AC-8 AC-9 AC-10 AC-11 BC-1 BC-2"
before="$(sources)"
run_page
assert_eq "BC-1: exit code" "0" "$page_code"
once "without a sheet" $task
assert_eq "BC-1: the sources without a sheet" "$before" "$(sources)"

# A sheet with one sentence in each summary and no details.
printf '{}' | write_task
before="$(sources)"
run_page
assert_eq "BC-1: exit code with the smallest sheet" "0" "$page_code"
once "with the smallest sheet" $task
told "with the smallest sheet" 4
assert_eq "BC-1: the sources with the smallest sheet" "$before" "$(sources)"

# A sheet with 3 sentences in each summary and 2 parts in the details of each section.
python3 -c '
import json
part = lambda s, n: {"steps": f"Part {n} of {s}", "items": [f"Item {n} of {s}", {"text": f"New item {n} of {s}", "change": "added"}]}
print(json.dumps({s: {"summary": [f"Sentence {n} of {s}." for n in (1, 2, 3)], "details": [part(s, 1), part(s, 2)]} for s in ("why", "how", "what", "test")}))
' | write_task
before="$(sources)"
run_page
assert_eq "BC-1: exit code with the largest sheet" "0" "$page_code"
once "with the largest sheet" $task
told "with the largest sheet" 12
assert_eq "BC-1: the sources with the largest sheet" "$before" "$(sources)"

# A sheet with a table, an output, and steps.
write_task <<'JSON'
{
  "what": {"details": [
    {"table": "Steps of the cart", "columns": ["Step", "After"],
     "rows": [["Step 1", {"text": "Shows 1"}], ["Step 3", {"text": "Shows 3"}]]},
    {"output": "What step 5 prints", "after": "5"}
  ]},
  "how": {"details": [
    {"steps": "How the cart runs", "items": [{"text": "Run step 1"}, {"text": "Empty the cart", "change": "added"}]}
  ]}
}
JSON
before="$(sources)"
run_page
assert_eq "BC-1: exit code with a sheet" "0" "$page_code"
once "with a sheet" $task
told "with a sheet" 4
assert_eq "BC-1: the sources with a sheet" "$before" "$(sources)"

# A record of red and a passing check change neither the full texts nor the sources.
add_test 3 tests/three.test.sh
red 3 tests/three.test.sh
touch impl-3
run_check "$spec" --all 'true'
before="$(sources)"
run_page
assert_eq "BC-1: exit code after a record" "0" "$page_code"
once "after a record" $task
assert_eq "BC-1: the sources after a record" "$before" "$(sources)"

# A second task changes AC-3 and adds AC-12.
rm "$sheet_file"
commit_all "first task"
reword 3
add_ac 12
reset_records
before="$(sources)"
run_page
assert_eq "BC-1: exit code in a second task" "0" "$page_code"
once "a second task" AC-3 AC-12
assert_eq "BC-1: the sources in a second task" "$before" "$(sources)"

# The smallest spec file, with a heading in a code block that is not an AC.
new_cart small
add_ac 1
printf '\n```\n### AC-2\n```\n' >> "$spec"
run_page
assert_eq "BC-1: one AC" "1" "$(count_of full-ac-1)"
assert_eq "BC-1: a heading in a code block" "0" "$(count_of full-ac-2)"
assert_eq "BC-1: the count of the smallest spec file" "Added 1" "$(shown count-added)"

finish
