"""Read a transcript that `claude -p --output-format stream-json` wrote.

events <file>  One line for each tool call of the main agent, in order:
               <n> TAB <tool> TAB <ok|error> TAB <the command or the file path>
steps <file>   One line for each text and each tool call of the main agent, in order:
               <n> TAB text TAB - TAB <the text>, or
               <n> TAB <tool> TAB <ok|error> TAB <the command, the file path, or the prompt>
output <file>  The output of every Bash call of the main agent, in order.
session <file> The ID of the session of the run.
result <file>  The last message of the run. Exit 1 when the run did not end normally.
"""
import json
import sys


def lines_of(path):
    """Yield the events of a transcript. A line that is no JSON object is skipped."""
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            try:
                item = json.loads(line)
            except ValueError:
                continue
            if isinstance(item, dict):
                yield item


def blocks_of(item):
    """Return the content blocks of an event.

    An event whose message is a text, such as the one that reports a refused
    permission, has no blocks.
    """
    message = item.get("message")
    content = message.get("content") if isinstance(message, dict) else None
    return content if isinstance(content, list) else []


def events(path):
    calls = []
    failed = set()
    for item in lines_of(path):
        if item.get("parent_tool_use_id"):
            continue
        for block in blocks_of(item):
            if not isinstance(block, dict):
                continue
            if block.get("type") == "tool_use":
                given = block.get("input") or {}
                detail = given.get("command") or given.get("file_path") or given.get("skill") or ""
                calls.append((block.get("id"), block.get("name", ""), " ".join(str(detail).split())))
            elif block.get("type") == "tool_result" and block.get("is_error"):
                failed.add(block.get("tool_use_id"))
    for n, (call, tool, detail) in enumerate(calls, 1):
        print(f"{n}\t{tool}\t{'error' if call in failed else 'ok'}\t{detail}")


def steps(path):
    found = []
    failed = set()
    for item in lines_of(path):
        if item.get("parent_tool_use_id"):
            continue
        for block in blocks_of(item):
            if not isinstance(block, dict):
                continue
            if block.get("type") == "text" and item.get("type") == "assistant" and (block.get("text") or "").strip():
                found.append((None, "text", " ".join(block["text"].split())))
            elif block.get("type") == "tool_use":
                given = block.get("input") or {}
                detail = given.get("command") or given.get("file_path") or given.get("skill") or given.get("prompt") or ""
                found.append((block.get("id"), block.get("name", ""), " ".join(str(detail).split())))
            elif block.get("type") == "tool_result" and block.get("is_error"):
                failed.add(block.get("tool_use_id"))
    for n, (call, kind, detail) in enumerate(found, 1):
        status = "-" if kind == "text" else "error" if call in failed else "ok"
        print(f"{n}\t{kind}\t{status}\t{detail}")


def session(path):
    for item in lines_of(path):
        if item.get("session_id"):
            print(item["session_id"])
            return
    sys.exit(1)


def output(path):
    bash = set()
    for item in lines_of(path):
        if item.get("parent_tool_use_id"):
            continue
        for block in blocks_of(item):
            if not isinstance(block, dict):
                continue
            if block.get("type") == "tool_use" and block.get("name") == "Bash":
                bash.add(block.get("id"))
            elif block.get("type") == "tool_result" and block.get("tool_use_id") in bash:
                text = block.get("content")
                if isinstance(text, list):
                    text = "\n".join(part.get("text", "") for part in text if isinstance(part, dict))
                print(text or "")


def result(path):
    last = None
    for item in lines_of(path):
        if item.get("type") == "result":
            last = item
    if last is None or last.get("is_error") or last.get("subtype") != "success":
        sys.exit(1)
    print(last.get("result") or "")


if __name__ == "__main__":
    if len(sys.argv) != 3 or sys.argv[1] not in ("events", "steps", "output", "session", "result"):
        sys.exit(__doc__)
    {"events": events, "steps": steps, "output": output, "session": session, "result": result}[sys.argv[1]](sys.argv[2])
