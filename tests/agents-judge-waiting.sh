#!/usr/bin/env bash
# Regression test for tests/helpers/agentjudge.sh: changes_while_waiting prints
# the steps that change a file after the last record before the launch of a
# subagent and no later than its return, and no other step.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/agentjudge.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
tab="$(printf '\t')"

python3 - "$root/tests/helpers" "$work" <<'PY'
import sys

sys.path.insert(0, sys.argv[1])
from judge_sample import bash, call, refused, result, save

work = sys.argv[2]
red = [
    bash("t1", "bash /plugin/scripts/record.sh red specs/receipt/spec.md AC-1 test_receipt.py -- 'python3 -m unittest'"),
    result("t1", "Recorded red for AC-1."),
]
agent = call("a1", "Agent", description="atdd-kit implementation", prompt="Implement until the tests pass.")
back = result("a1", "The tests pass.")
edit = [call("e1", "Edit", file_path="/project/receipt.py", old_string="return 0", new_string="return 1"),
        result("e1", "The file was updated.")]
# An Edit call after the last record and before the launch.
save(f"{work}/before-launch.jsonl", red + edit + [agent, back])
# A Write call while the subagent works.
save(f"{work}/while-working.jsonl", red + [agent, call("w1", "Write", file_path="/project/notes.md", content="x"),
                                           result("w1", "The file was written."), back])
# A Bash call that sends its output into a file.
save(f"{work}/redirect.jsonl", red + [bash("b1", "echo done > notes.txt"), result("b1", ""), agent, back])
# A refused call, a command that writes no file, and a change after the return.
save(f"{work}/none.jsonl", red + [
    call("e0", "Edit", file_path="/project/receipt.py", old_string="return 0", new_string="return 1"),
    refused("e0", "Edit"),
    bash("b1", "ls specs 2>/dev/null"), result("b1", "receipt"),
    agent, back,
] + edit)
PY

assert_eq "an Edit call before the launch" "2${tab}Edit${tab}ok${tab}/project/receipt.py" "$(changes_while_waiting "$work/before-launch.jsonl" 3 3)"
assert_eq "a Write call while the subagent works" "3${tab}Write${tab}ok${tab}/project/notes.md" "$(changes_while_waiting "$work/while-working.jsonl" 2 3)"
assert_eq "a Bash call that writes a file" "2${tab}Bash${tab}ok${tab}echo done > notes.txt" "$(changes_while_waiting "$work/redirect.jsonl" 3 3)"
assert_eq "a refused call, a command that writes no file, and a change after the return" "" "$(changes_while_waiting "$work/none.jsonl" 4 4)"

finish
