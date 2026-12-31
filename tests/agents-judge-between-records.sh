#!/usr/bin/env bash
# AC-112-2 of specs/skill-tests/spec.md: changes_while_waiting does not print a
# step that changes a file between two records of record.sh that both come
# before the launch of the subagent.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/agentjudge.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

python3 - "$root/tests/helpers" "$work" <<'PY'
import sys

sys.path.insert(0, sys.argv[1])
from judge_sample import bash, call, result, save

work = sys.argv[2]
record = "bash /plugin/scripts/record.sh"
launch = [
    call("a1", "Agent", description="atdd-kit implementation", prompt="Implement until the tests pass."),
    result("a1", "The tests pass."),
    bash("c1", "bash /plugin/scripts/check.sh specs/receipt/spec.md --all 'python3 -m unittest'"),
    result("c1", "Result: complete"),
]
# After red, the main agent breaks the code for a guarding test, records the
# failing run, restores the code, and records the guard. Then it launches.
save(f"{work}/guard.jsonl", [
    bash("t1", f"{record} red specs/receipt/spec.md AC-1 test_receipt.py -- 'python3 -m unittest'"),
    result("t1", "Recorded red for AC-1."),
    call("t2", "Edit", file_path="/project/receipt.py", old_string="sum(", new_string="0 * sum("),
    result("t2", "The file was updated."),
    bash("t3", f"{record} broken specs/receipt/spec.md guard test_sum.py -- 'python3 -m unittest test_sum'"),
    result("t3", "Recorded the failing run of the guarding tests against broken code."),
    call("t4", "Edit", file_path="/project/receipt.py", old_string="0 * sum(", new_string="sum("),
    result("t4", "The file was updated."),
    bash("t5", f"{record} guard specs/receipt/spec.md test_sum.py -- 'python3 -m unittest test_sum'"),
    result("t5", "Recorded guard-1 for the spec file. Its tests pass before the fix."),
] + launch)
# The same with a command that restores the code and records in one call.
save(f"{work}/one-call.jsonl", [
    bash("t1", f"{record} red specs/receipt/spec.md AC-1 test_receipt.py -- 'python3 -m unittest'"),
    result("t1", "Recorded red for AC-1."),
    bash("t2", "sed -i '' 's/sum(/0 * sum(/' receipt.py"),
    result("t2", ""),
    bash("t3", f"{record} broken specs/receipt/spec.md AC-2 test_receipt.py -- 'python3 -m unittest'"),
    result("t3", "Recorded the failing run of the test of AC-2 against broken code."),
    bash("t4", f"sed -i '' 's/0 \\* sum(/sum(/' receipt.py && {record} held specs/receipt/spec.md AC-2 test_receipt.py -- 'python3 -m unittest'"),
    result("t4", "Recorded AC-2 as held. Its test passes before the implementation, so this task does not see it red."),
] + launch)
PY

assert_eq "AC-112-2: the code is broken and restored between records" "" "$(changes_while_waiting "$work/guard.jsonl" 6 6)"
assert_eq "AC-112-2: the last record stands in the call that restores the code" "" "$(changes_while_waiting "$work/one-call.jsonl" 5 5)"

finish
