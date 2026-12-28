# Write a small transcript for the tests of transcript.py. Source assert.sh first.
#
# write_transcript <file> [text-message]: one text, one Read call, one Bash call
# that fails, one Bash call that passes, and one tool call of a subagent.
# With the second argument, events whose message is a text stand between them.
write_transcript() {
  python3 - "$1" "${2:-}" <<'PY'
import json, sys

path, extra = sys.argv[1], sys.argv[2]
refused = {"type": "system", "subtype": "permission_denied", "message": "Claude requested permissions to edit a file."}
note = {"type": "system", "subtype": "note", "message": "a text and no object"}


def assistant(*blocks, parent=None):
    return {"type": "assistant", "parent_tool_use_id": parent, "message": {"content": list(blocks)}}


def result(call, output, error=False):
    block = {"type": "tool_result", "tool_use_id": call, "content": output, "is_error": error}
    return {"type": "user", "parent_tool_use_id": None, "message": {"content": [block]}}


events = [
    {"type": "system", "subtype": "init", "session_id": "sample-session-1"},
    assistant({"type": "text", "text": "Task type: bug fix"}),
    assistant({"type": "tool_use", "id": "t1", "name": "Read", "input": {"file_path": "specs/cart/spec.md"}}),
    result("t1", "# cart"),
    assistant({"type": "tool_use", "id": "t2", "name": "Bash", "input": {"command": "sh tests/one.test.sh"}}),
    result("t2", "FAIL: one", error=True),
    assistant({"type": "tool_use", "id": "s1", "name": "Bash", "input": {"command": "ls"}}, parent="t9"),
    assistant({"type": "tool_use", "id": "t3", "name": "Bash", "input": {"command": "sh tests/all.sh"}}),
    result("t3", "OK: all"),
    {"type": "result", "subtype": "success", "is_error": False, "result": "Result: complete"},
]
if extra:
    events[2:2] = [refused]
    events[6:6] = [note]
    events.append(refused)
with open(path, "w", encoding="utf-8") as f:
    for event in events:
        f.write(json.dumps(event) + "\n")
PY
}
