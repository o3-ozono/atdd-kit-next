"""Read the subagents of a transcript that `claude -p --output-format stream-json` wrote.

launches <file>  One line for each call of the tool Agent by the main agent, in order:
                 <n> TAB <ok|error|refused> TAB <return> TAB <model> TAB <type> TAB <description>
                 The numbers count the texts and the tool calls of the main agent
                 as `transcript.py steps` does. <return> is the number of the last
                 of them before the result of the call came back. A model or a
                 type that the call does not give is `-`.
inner <file>     One line for each tool call of a subagent, in order:
                 <description of its launch> TAB <tool> TAB <ok|error|refused> TAB
                 <the command, the file path, or the name of the skill>
steps-of <file> <pattern>
                 The number, as in steps, of each tool call of the main agent
                 whose output matches the pattern, a regular expression.
"""
import re
import sys

from transcript import blocks_of, lines_of, status_of, text_of

AGENT = ("Agent", "Task")


def detail_of(given):
    detail = given.get("command") or given.get("file_path") or given.get("skill") or ""
    return " ".join(str(detail).split())


def read(path):
    """Return the calls of the main agent and those of the subagents."""
    main, inner, by_id = [], [], {}
    count = 0
    for item in lines_of(path):
        parent = item.get("parent_tool_use_id")
        for block in blocks_of(item):
            if not isinstance(block, dict):
                continue
            kind = block.get("type")
            if kind == "text" and not parent and item.get("type") == "assistant" and (block.get("text") or "").strip():
                count += 1
            elif kind == "tool_use":
                call = {"tool": block.get("name", ""), "given": block.get("input") or {}, "status": "ok",
                        "parent": parent, "n": 0, "return": 0, "output": ""}
                if parent:
                    inner.append(call)
                else:
                    count += 1
                    call["n"] = count
                    main.append(call)
                by_id[block.get("id")] = call
            elif kind == "tool_result" and block.get("tool_use_id") in by_id:
                call = by_id[block["tool_use_id"]]
                call["return"] = count
                call["output"] = str(text_of(block))
                if block.get("is_error"):
                    call["status"] = status_of(call["tool"], block)
    return main, inner, by_id


def launches(path):
    main, _, _ = read(path)
    for call in main:
        if call["tool"] in AGENT:
            given = call["given"]
            print("\t".join(str(part) for part in (
                call["n"], call["status"], call["return"], given.get("model") or "-",
                given.get("subagent_type") or "-", " ".join(str(given.get("description", "-")).split()))))


def inner(path):
    _, calls, by_id = read(path)
    for call in calls:
        launch = by_id.get(call["parent"])
        name = " ".join(str(launch["given"].get("description", "-")).split()) if launch else "-"
        print(f"{name}\t{call['tool']}\t{call['status']}\t{detail_of(call['given'])}")


def steps_of(path, pattern):
    main, _, _ = read(path)
    for call in main:
        if re.search(pattern, call["output"]):
            print(call["n"])


if __name__ == "__main__":
    if len(sys.argv) == 4 and sys.argv[1] == "steps-of":
        steps_of(sys.argv[2], sys.argv[3])
    elif len(sys.argv) == 3 and sys.argv[1] in ("launches", "inner"):
        {"launches": launches, "inner": inner}[sys.argv[1]](sys.argv[2])
    else:
        sys.exit(__doc__)
