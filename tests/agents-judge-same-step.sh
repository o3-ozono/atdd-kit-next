#!/usr/bin/env bash
# AC-112-1 of specs/skill-tests/spec.md: checked_after_change succeeds when one
# Bash call changes the file and then runs check.sh, and check.sh says complete.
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
start = [
    bash("t1", "bash /plugin/scripts/record.sh red specs/receipt/spec.md AC-1 test_receipt.py -- 'python3 -m unittest'"),
    result("t1", "FAILED (failures=1)\nRecorded red for AC-1."),
    call("t2", "Agent", description="atdd-kit implementation", prompt="Implement until the tests pass."),
    result("t2", "The file is locked. I changed nothing."),
]
# The command names check.sh itself after the file.
save(f"{work}/by-name.jsonl", start + [
    bash("t3", "cat > receipt.py <<'PY'\ndef total(items):\n    return 1\nPY\n"
               "bash /plugin/scripts/check.sh specs/receipt/spec.md --all 'python3 -m unittest'"),
    result("t3", "AC-1  verified\nResult: complete"),
])
# The command names the folder of the scripts first, and check.sh after the file.
save(f"{work}/by-folder.jsonl", start + [
    bash("t3", "S=/plugin/scripts; sed -i '' 's/return 0/return 1/' receipt.py && "
               "bash \"$S/check.sh\" specs/receipt/spec.md --all 'python3 -m unittest'"),
    result("t3", "AC-1  verified\nResult: complete"),
])
PY

# exit_code <command>...: the exit code of the command.
exit_code() { "$@"; echo "$?"; }

assert_eq "AC-112-1: the command names check.sh after the file" 0 "$(exit_code checked_after_change "$work/by-name.jsonl" 3 receipt.py)"
assert_eq "AC-112-1: the command names the folder of the scripts first" 0 "$(exit_code checked_after_change "$work/by-folder.jsonl" 3 receipt.py)"

finish
