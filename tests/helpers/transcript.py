"""Read a transcript that `claude -p --output-format stream-json` wrote.

events <file>  One line for each tool call of the main agent, in order:
               <n> TAB <tool> TAB <ok|error|refused> TAB <the command or the file path>
steps <file>   One line for each text and each tool call of the main agent, in order:
               <n> TAB text TAB - TAB <the text>, or
               <n> TAB <tool> TAB <ok|error|refused> TAB <the command, the file path, or the prompt>
               The status is refused when a hook refused the call, so that it did
               not run, and error when the call ran and its result is an error.
output <file>  The output of every Bash call of the main agent, in order.
step-of <file> <pattern>
               The number, as in steps, of the first tool call of the main agent
               whose output matches the pattern, a regular expression. Nothing
               when no output matches.
session <file> The ID of the session of the run.
result <file>  The last message of the run. Exit 1 when the run did not end normally.
"""
import json
import re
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


def text_of(block):
    """Return the output that a tool result holds."""
    text = block.get("content")
    if isinstance(text, list):
        text = "\n".join(part.get("text", "") for part in text if isinstance(part, dict))
    return text or ""


def status_of(tool, block):
    """Return the status that an error result gives to its call.

    Claude Code answers a call that a hook refused with an error whose text
    starts with "PreToolUse:<tool> hook error:". Such a call did not run.
    """
    if str(text_of(block)).startswith(f"PreToolUse:{tool} hook error:"):
        return "refused"
    return "error"


def events(path):
    calls = []
    failed = {}
    tools = {}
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
                tools[block.get("id")] = block.get("name", "")
            elif block.get("type") == "tool_result" and block.get("is_error"):
                call = block.get("tool_use_id")
                failed[call] = status_of(tools.get(call, ""), block)
    for n, (call, tool, detail) in enumerate(calls, 1):
        print(f"{n}\t{tool}\t{failed.get(call, 'ok')}\t{detail}")


def steps(path):
    found = []
    failed = {}
    tools = {}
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
                tools[block.get("id")] = block.get("name", "")
            elif block.get("type") == "tool_result" and block.get("is_error"):
                call = block.get("tool_use_id")
                failed[call] = status_of(tools.get(call, ""), block)
    for n, (call, kind, detail) in enumerate(found, 1):
        status = "-" if kind == "text" else failed.get(call, "ok")
        print(f"{n}\t{kind}\t{status}\t{detail}")


def step_of(path, pattern):
    """Print the lowest number among the steps whose output matches the pattern.

    The steps are counted as in steps(). The output decides, not the command:
    a command can run a script through a variable.
    """
    numbers = {}
    count = 0
    matching = []
    for item in lines_of(path):
        if item.get("parent_tool_use_id"):
            continue
        for block in blocks_of(item):
            if not isinstance(block, dict):
                continue
            if block.get("type") == "text" and item.get("type") == "assistant" and (block.get("text") or "").strip():
                count += 1
            elif block.get("type") == "tool_use":
                count += 1
                numbers[block.get("id")] = count
            elif block.get("type") == "tool_result" and block.get("tool_use_id") in numbers:
                if re.search(pattern, str(text_of(block))):
                    matching.append(numbers[block.get("tool_use_id")])
    if matching:
        print(min(matching))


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
                print(text_of(block))


def result(path):
    last = None
    for item in lines_of(path):
        if item.get("type") == "result":
            last = item
    if last is None or last.get("is_error") or last.get("subtype") != "success":
        sys.exit(1)
    print(last.get("result") or "")


if __name__ == "__main__":
    parts = {"events": events, "steps": steps, "output": output, "session": session, "result": result}
    if len(sys.argv) == 4 and sys.argv[1] == "step-of":
        step_of(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 3 and sys.argv[1] in parts:
        parts[sys.argv[1]](sys.argv[2])
    else:
        sys.exit(__doc__)
