#!/usr/bin/env bash
# AC-20-1 of specs/skill-tests/spec.md: transcript.py step-of prints the lowest
# number among the steps of the tool calls of the main agent whose output
# matches the pattern, whether or not the command of the call holds the text
# that its output matches.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
transcript_py="$root/tests/helpers/transcript.py"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Four transcripts. The line that record.sh prints for a held record stands in
# the output of some calls, and the same words stand in a text of the agent and
# in the output of a call of a subagent.
python3 - "$work" <<'PY'
import json, sys

work = sys.argv[1]
held = "Recorded AC-%d as held. Its test passes before the implementation, so this task does not see it red."


def text(words):
    return {"type": "assistant", "parent_tool_use_id": None, "message": {"content": [{"type": "text", "text": words}]}}


def call(ident, command, parent=None):
    block = {"type": "tool_use", "id": ident, "name": "Bash", "input": {"command": command}}
    return {"type": "assistant", "parent_tool_use_id": parent, "message": {"content": [block]}}


def calls(*pairs):
    blocks = [{"type": "tool_use", "id": i, "name": "Bash", "input": {"command": c}} for i, c in pairs]
    return {"type": "assistant", "parent_tool_use_id": None, "message": {"content": blocks}}


def result(ident, output, parent=None):
    block = {"type": "tool_result", "tool_use_id": ident, "content": output, "is_error": False}
    return {"type": "user", "parent_tool_use_id": parent, "message": {"content": [block]}}


def write(name, events):
    with open(f"{work}/{name}.jsonl", "w", encoding="utf-8") as f:
        for event in [{"type": "system", "subtype": "init", "session_id": "sample-session-1"}] + events:
            f.write(json.dumps(event) + "\n")


through_a_variable = 'R=/plugin/scripts/record.sh; bash "$R" held specs/discount/spec.md AC-2 test_discount.py -- "python3 -m unittest"'
by_its_name = 'bash /plugin/scripts/record.sh held specs/discount/spec.md AC-3 test_discount.py -- "python3 -m unittest"'

write("variable", [
    text("I will see the test fail. " + held % 9),
    call("s1", by_its_name, parent="t9"),
    result("s1", held % 7, parent="t9"),
    call("t1", "cat discount.py"),
    result("t1", "def price_to_pay(total):"),
    call("t2", through_a_variable),
    result("t2", "Ran 1 test\nOK\n" + held % 2),
    call("t3", by_its_name),
    result("t3", held % 3),
])
write("name", [
    text("Task type: behavior change"),
    call("t1", "cat discount.py"),
    result("t1", "def price_to_pay(total):"),
    call("t3", by_its_name),
    result("t3", [{"type": "text", "text": "Ran 1 test"}, {"type": "text", "text": held % 3}]),
])
write("order", [
    calls(("t4", through_a_variable), ("t5", by_its_name)),
    result("t5", held % 3),
    result("t4", held % 2),
])
write("none", [
    text(held % 9),
    call("s1", by_its_name, parent="t9"),
    result("s1", held % 7, parent="t9"),
    call("t1", "cat discount.py"),
    result("t1", "def price_to_pay(total):"),
])
PY

pattern='Recorded AC-[0-9]+ as held'

# step_with <name> <text>: the number that transcript.py steps gives to the
# step whose line holds the text.
step_with() {
  python3 "$transcript_py" steps "$work/$1.jsonl" | awk -F '\t' -v t="$2" 'index($4, t) { print $1; exit }'
}

# step_of <name>: what transcript.py step-of prints for the pattern, and its exit code.
step_of() {
  got="$(python3 "$transcript_py" step-of "$work/$1.jsonl" "$pattern" 2>&1)"
  code=$?
}

# The command holds no "record.sh held", and its output holds the line. A text
# with the same words and a call of a subagent come before it.
expected="$(step_with variable '"$R" held')"
assert_eq "variable: the sample has the call as the third step" 3 "$expected"
step_of variable
assert_eq "variable: exit code" 0 "$code"
assert_eq "variable: the step of the call that names the script through a variable" "$expected" "$got"

# The command holds "record.sh held", and the output comes in parts.
expected="$(step_with name 'record.sh held')"
assert_eq "name: the sample has the call as the third step" 3 "$expected"
step_of name
assert_eq "name: exit code" 0 "$code"
assert_eq "name: the step of the call that names the script" "$expected" "$got"

# Two calls match, and the result of the later call comes first.
expected="$(step_with order '"$R" held')"
assert_eq "order: the sample has the call as the first step" 1 "$expected"
step_of order
assert_eq "order: exit code" 0 "$code"
assert_eq "order: the lowest number among the steps that match" "$expected" "$got"

# No output of a tool call of the main agent matches.
step_of none
assert_eq "none: exit code" 0 "$code"
assert_eq "none: nothing is printed" "" "$got"

finish
