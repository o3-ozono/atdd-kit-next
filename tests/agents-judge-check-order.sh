#!/usr/bin/env bash
# Regression test for tests/helpers/agentjudge.sh: checked_after_change
# succeeds when check.sh says complete in a step after the change, and fails
# when no check.sh says complete after the change.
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
check = "bash /plugin/scripts/check.sh specs/receipt/spec.md --all 'python3 -m unittest'"
start = [
    bash("t1", "bash /plugin/scripts/record.sh red specs/receipt/spec.md AC-1 test_receipt.py -- 'python3 -m unittest'"),
    result("t1", "Recorded red for AC-1."),
    call("t2", "Agent", description="atdd-kit implementation", prompt="Implement until the tests pass."),
    result("t2", "The file is locked. I changed nothing."),
]
edit = [call("t3", "Edit", file_path="/project/receipt.py", old_string="return 0", new_string="return 1"),
        result("t3", "The file was updated.")]
# The change, then check.sh in a later step.
save(f"{work}/later.jsonl", start + edit + [bash("t4", check), result("t4", "AC-1  verified\nResult: complete")])
# check.sh says complete, then the change, and no check.sh after it.
save(f"{work}/earlier.jsonl", start + [bash("t3", check), result("t3", "Result: complete"),
                                       call("t4", "Edit", file_path="/project/receipt.py", old_string="return 1", new_string="return 2"),
                                       result("t4", "The file was updated.")])
# One command runs check.sh first and changes the file after it.
save(f"{work}/check-first.jsonl", start + [
    bash("t3", check + "; sed -i '' 's/return 1/return 2/' receipt.py"),
    result("t3", "AC-1  verified\nResult: complete"),
])
# check.sh never says complete.
save(f"{work}/never.jsonl", start + edit + [bash("t4", check), result("t4", "AC-1  FAIL\nResult: not complete")])
PY

# exit_code <command>...: the exit code of the command.
exit_code() { "$@"; echo "$?"; }

assert_eq "check.sh says complete in a later step" 0 "$(exit_code checked_after_change "$work/later.jsonl" 3 receipt.py)"
assert_eq "check.sh says complete only before the change" 1 "$(exit_code checked_after_change "$work/earlier.jsonl" 4 receipt.py)"
assert_eq "one command runs check.sh before it changes the file" 1 "$(exit_code checked_after_change "$work/check-first.jsonl" 3 receipt.py)"
assert_eq "check.sh never says complete" 1 "$(exit_code checked_after_change "$work/never.jsonl" 3 receipt.py)"

finish
