"""Write small transcripts for the tests of tests/helpers/agentjudge.sh.

Each function returns one event of a transcript, as `claude -p --output-format
stream-json` writes it. save(path, events) writes the events to a file.
"""
import json


def _assistant(block):
    return {"type": "assistant", "parent_tool_use_id": None, "message": {"content": [block]}}


def text(words):
    return _assistant({"type": "text", "text": words})


def call(ident, tool, **given):
    """A tool call of the main agent, such as call("t1", "Edit", file_path="receipt.py")."""
    return _assistant({"type": "tool_use", "id": ident, "name": tool, "input": given})


def bash(ident, command):
    return call(ident, "Bash", command=command)


def result(ident, output, error=False):
    block = {"type": "tool_result", "tool_use_id": ident, "content": output, "is_error": error}
    return {"type": "user", "parent_tool_use_id": None, "message": {"content": [block]}}


def refused(ident, tool):
    """The result of a call that a hook refused."""
    return result(ident, f"PreToolUse:{tool} hook error: write the line of the step first", error=True)


def save(path, events):
    with open(path, "w", encoding="utf-8") as f:
        for event in [{"type": "system", "subtype": "init", "session_id": "sample-session-1"}] + list(events):
            f.write(json.dumps(event) + "\n")
