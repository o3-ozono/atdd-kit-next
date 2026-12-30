"""A stand-in for the tool with which an agent asks the user a question.

`claude -p` offers no such tool, because nobody is there to answer. A test gives
the run this server instead, so that it can see whether a skill asks with a tool.

The server speaks the Model Context Protocol over the standard input and output:
one JSON-RPC message in each line. It offers one tool, ask_user. Each call adds
its arguments as one JSON line to the file that ASK_LOG names. For each question
of the call, it takes the first line from the file that ASK_ANSWERS names and
returns it as the answer of the user. When no line is left, the call fails with
the message that the user gave no answer.
"""
import json
import os
import sys

# The description says what the tool does and not when to use it, so that a test
# sees what a skill tells the agent, and not what the tool tells it. The form of
# the arguments follows `AskUserQuestion` of Claude Code: each question has two
# to four options.
TOOL = {
    "name": "ask_user",
    "description": "Asks the user questions and returns the answers of the user.",
    "inputSchema": {
        "type": "object",
        "properties": {
            "questions": {
                "type": "array",
                "minItems": 1,
                "maxItems": 4,
                "items": {
                    "type": "object",
                    "properties": {
                        "question": {"type": "string", "description": "The question, as the user reads it."},
                        "header": {"type": "string", "description": "A label of a few words for the question."},
                        "options": {
                            "type": "array",
                            "description": "Answers to pick from. The user can always write another answer.",
                            "minItems": 2,
                            "maxItems": 4,
                            "items": {
                                "type": "object",
                                "properties": {
                                    "label": {"type": "string"},
                                    "description": {"type": "string"},
                                },
                                "required": ["label", "description"],
                            },
                        },
                    },
                    "required": ["question", "header", "options"],
                },
            }
        },
        "required": ["questions"],
    },
}


def next_answer():
    """Take the first line from the file of answers. None when no line is left."""
    path = os.environ.get("ASK_ANSWERS", "")
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except OSError:
        lines = []
    if not lines:
        return None
    with open(path, "w", encoding="utf-8") as f:
        f.write("".join(line + "\n" for line in lines[1:]))
    return lines[0]


def call(arguments):
    log = os.environ.get("ASK_LOG", "")
    if log:
        with open(log, "a", encoding="utf-8") as f:
            f.write(json.dumps(arguments, ensure_ascii=False) + "\n")
    questions = arguments.get("questions")
    if not isinstance(questions, list) or not questions:
        questions = [{"question": ""}]
    parts = []
    for item in questions:
        text = next_answer()
        if text is None:
            return {"content": [{"type": "text", "text": "The user gave no answer."}], "isError": True}
        question = item.get("question", "") if isinstance(item, dict) else ""
        parts.append('"%s"="%s"' % (question, text))
    return {"content": [{"type": "text", "text": "The user answered: " + ", ".join(parts)}], "isError": False}


def answer(message):
    method = message.get("method")
    if method == "initialize":
        version = message.get("params", {}).get("protocolVersion", "2024-11-05")
        return {"protocolVersion": version, "capabilities": {"tools": {}}, "serverInfo": {"name": "ask", "version": "1"}}
    if method == "tools/list":
        return {"tools": [TOOL]}
    if method == "tools/call":
        return call(message.get("params", {}).get("arguments", {}))
    if method == "ping":
        return {}
    return None


def main():
    for line in sys.stdin:
        try:
            message = json.loads(line)
        except ValueError:
            continue
        # A message without an ID is a notification and gets no reply.
        if not isinstance(message, dict) or "id" not in message:
            continue
        result = answer(message)
        if result is None:
            reply = {"jsonrpc": "2.0", "id": message["id"], "error": {"code": -32601, "message": "Method not found"}}
        else:
            reply = {"jsonrpc": "2.0", "id": message["id"], "result": result}
        sys.stdout.write(json.dumps(reply) + "\n")
        sys.stdout.flush()


if __name__ == "__main__":
    main()
