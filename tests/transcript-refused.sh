#!/usr/bin/env bash
# AC-42-1 of specs/skill-tests/spec.md: transcript.py prints the status
# refused for a tool call whose result is marked as an error and starts with
# "PreToolUse:<tool> hook error:".
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
transcript_py="$root/tests/helpers/transcript.py"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
tab="$(printf '\t')"

python3 - "$work/refused.jsonl" <<'PY'
import json, sys


def assistant(*blocks):
    return {"type": "assistant", "parent_tool_use_id": None, "message": {"content": list(blocks)}}


def call(ident, name, **given):
    return assistant({"type": "tool_use", "id": ident, "name": name, "input": given})


def result(ident, output, error=False):
    block = {"type": "tool_result", "tool_use_id": ident, "content": output, "is_error": error}
    return {"type": "user", "parent_tool_use_id": None, "message": {"content": [block]}}


events = [
    {"type": "system", "subtype": "init", "session_id": "sample-session-2"},
    # A hook refused the call.
    call("t1", "Bash", command="cat > test_one.py"),
    result("t1", "PreToolUse:Bash hook error: tell the place first", error=True),
    assistant({"type": "text", "text": "The page is at .atdd-kit/page/x.html"}),
    # The command ran and failed.
    call("t2", "Bash", command="sh tests/one.test.sh"),
    result("t2", "Exit code 1", error=True),
    # A hook refused a call of another tool.
    call("t3", "Write", file_path="test_two.py"),
    result("t3", "PreToolUse:Write hook error: tell the place first", error=True),
    # The same words in a result that is no error: the call ran.
    call("t4", "Bash", command="cat notes.txt"),
    result("t4", "PreToolUse:Bash hook error: a line of a file"),
    # An error whose text holds the words, and does not start with them.
    call("t5", "Bash", command="sh tests/two.test.sh"),
    result("t5", "FAIL: PreToolUse:Bash hook error: in the output", error=True),
    # The name of another tool stands in the text.
    call("t6", "Edit", file_path="test_two.py"),
    result("t6", "PreToolUse:Bash hook error: for another tool", error=True),
    {"type": "result", "subtype": "success", "is_error": False, "result": "done"},
]
with open(sys.argv[1], "w", encoding="utf-8") as f:
    for event in events:
        f.write(json.dumps(event) + "\n")
PY

events="$(python3 "$transcript_py" events "$work/refused.jsonl")"
assert_eq "events: exit code" 0 "$?"
assert_eq "events: the status of each call" "1${tab}Bash${tab}refused${tab}cat > test_one.py
2${tab}Bash${tab}error${tab}sh tests/one.test.sh
3${tab}Write${tab}refused${tab}test_two.py
4${tab}Bash${tab}ok${tab}cat notes.txt
5${tab}Bash${tab}error${tab}sh tests/two.test.sh
6${tab}Edit${tab}error${tab}test_two.py" "$events"

steps="$(python3 "$transcript_py" steps "$work/refused.jsonl")"
assert_eq "steps: exit code" 0 "$?"
assert_eq "steps: the status of each call" "1${tab}Bash${tab}refused${tab}cat > test_one.py
2${tab}text${tab}-${tab}The page is at .atdd-kit/page/x.html
3${tab}Bash${tab}error${tab}sh tests/one.test.sh
4${tab}Write${tab}refused${tab}test_two.py
5${tab}Bash${tab}ok${tab}cat notes.txt
6${tab}Bash${tab}error${tab}sh tests/two.test.sh
7${tab}Edit${tab}error${tab}test_two.py" "$steps"

finish
