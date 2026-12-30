#!/usr/bin/env python3
"""Keep two lines of a flow from going unwritten: the line of the first step, and
the line of the step after `atdd`. lines.sh runs this file.

usage: lines.py read|text|tool <state-folder>
       The event stands on standard input, as the JSON object that Claude Code
       passes to a hook.

read   After a Bash call. When the command holds steps.sh and the output holds
       the steps from the line "1. interview" on, the line of the first step
       waits in the session from here on.
text   For a text of the reply. A text with a line that starts with
       "Step 1 of " ends the wait, and the session is past its first step line
       until a text shows a report. From the line of the step `atdd` on, the
       line of the step after it waits, until a text shows the line of another
       step. A text that shows a report ends all of these.
tool   Before a call of Bash, Skill, Write, or Edit. While the line of the first
       step waits, a call that does not read the flow is refused. While the line
       of the step after `atdd` waits, a call that does the work of that step is
       refused, and no other call: the atdd skill makes many calls before that
       step. The reason of a refusal holds the line.

The state folder holds one file for each session in which a line waits or which
is past its first step line.
Every way out but a refusal prints nothing and exits with 0, so that Claude
Code runs the call when something is missing or unreadable.
"""
import fcntl
import json
import os
import re
import sys
import time

# Seconds for which `tool` looks for the text with the line before it refuses.
# In an interactive session, Claude Code starts the hook for the last line of a
# text and the hook for the tool call that follows it at the same time.
WAIT = 1.0
# Calls whose hooks start less than this many seconds after the hook of the
# first refused call of a round started belong to that round: the calls of one
# reply arrive together.
ROUND = 2.0
# Rounds of refusals for one wait. After them the hook gives up, so that a
# session whose texts never reach it does not stop for good.
ROUNDS = 2
# Seconds after which the file of a session that never ended is removed.
OLD = 24 * 60 * 60

TOOLS = ("Bash", "Skill", "Write", "Edit")
STEP = re.compile(r"(\d+)\. (.+)")
STEP_LINE = re.compile(r"Step \d+ of \d+: ")
ATDD_LINE = re.compile(r"Step \d+ of \d+: atdd\. Next: ")

# The start of a here-document: the dash, and the word that ends it.
HERE_DOCUMENT = re.compile(r"<<(-?)[ \t]*([\"']?)([A-Za-z_]\w*)\2")
DOUBLE_QUOTED = re.compile(r'"((?:[^"\\]|\\.)*)"?', re.DOTALL)
ASSIGNMENT = re.compile(r"[A-Za-z_]\w*\+?=")
# Words that can stand before a simple command.
RESERVED = ("!", "{", "if", "then", "elif", "else", "while", "until", "do", "time")
# Options of git whose value can be the next word.
GIT_VALUE_OPTIONS = ("-C", "-c", "--git-dir", "--work-tree", "--namespace", "--config-env", "--attr-source")


class State:
    """What the hooks know about one session, kept in a file under a lock.

    steps  the steps that steps.sh printed last
    line   the line of the first step, while it waits
    past   true while the session is past its first step line
    next   true while the line of the step after `atdd` waits
    tail   the unfinished last line of a text that goes on, with the ID of the text
    """

    def __init__(self, folder, session):
        self.path = os.path.join(folder, session + ".json")
        self.lock_path = os.path.join(folder, session + ".lock")
        self.lock = None
        self.data = None

    def exists(self):
        return os.path.exists(self.path)

    def __enter__(self):
        os.makedirs(os.path.dirname(self.path), mode=0o700, exist_ok=True)
        self.lock = open(self.lock_path, "w")
        fcntl.flock(self.lock, fcntl.LOCK_EX)
        self.data = self.read()
        return self

    def __exit__(self, *error):
        self.lock.close()

    def read(self):
        try:
            with open(self.path, encoding="utf-8") as f:
                data = json.load(f)
        except (OSError, ValueError):
            return {}
        return data if isinstance(data, dict) else {}

    def save(self):
        """Write the state, or remove its files when the session holds nothing."""
        if not self.data.get("line") and not self.data.get("past"):
            for path in (self.path, self.lock_path):
                try:
                    os.remove(path)
                except OSError:
                    pass
            return
        tmp = f"{self.path}.{os.getpid()}"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(self.data, f)
        os.replace(tmp, self.path)


def output_of(response):
    """Return the output of a Bash call from the result that Claude Code passes."""
    if isinstance(response, dict):
        return "\n".join(str(response.get(key) or "") for key in ("stdout", "stderr"))
    if isinstance(response, str):
        return response
    return ""


def steps_of(output):
    """Return the steps that steps.sh printed: the numbered lines from "1. interview" on."""
    steps = []
    for raw in output.splitlines():
        line = raw.strip()
        found = STEP.fullmatch(line)
        if not steps:
            if line == "1. interview":
                steps.append("interview")
            continue
        if not found or int(found.group(1)) != len(steps) + 1:
            break
        steps.append(found.group(2))
    return steps


def step_after_atdd(steps):
    """Return the step after `atdd` and its line, or two times None."""
    if not isinstance(steps, list) or "atdd" not in steps[:-1]:
        return None, None
    at = steps.index("atdd") + 1
    end = f"Next: {steps[at + 1]}." if at + 1 < len(steps) else "This is the last step."
    return steps[at], f"Step {at + 1} of {len(steps)}: {steps[at]}. {end}"


def simple_commands(text):
    """Yield the words of each simple command of a shell command.

    The bodies of here-documents and the comments are left out. This is no full
    parser: it follows quotes, so that a text that only names a command does not
    count as that command.
    """
    words, word, bodies, i = [], None, [], 0
    while i < len(text):
        c = text[i]
        here = None if text.startswith("<<<", i) else HERE_DOCUMENT.match(text, i)
        if c == "\\":
            if text[i + 1:i + 2] != "\n":
                word = (word or "") + text[i + 1:i + 2]
            i += 2
        elif c == "'":
            end = text.find("'", i + 1)
            end = len(text) if end < 0 else end
            word = (word or "") + text[i + 1:end]
            i = end + 1
        elif c == '"':
            quoted = DOUBLE_QUOTED.match(text, i)
            word = (word or "") + quoted.group(1)
            i = quoted.end()
        elif c == "#" and word is None:
            end = text.find("\n", i)
            i = len(text) if end < 0 else end
        elif text.startswith("<<<", i):
            i += 3
        elif here:
            bodies.append((here.group(1), here.group(3)))
            i = here.end()
        elif c in " \t;&|()\n":
            if word is not None:
                words.append(word)
                word = None
            if c not in " \t":
                yield words
                words = []
            i += 1
            if c == "\n":
                for dash, name in bodies:
                    while i < len(text):
                        end = text.find("\n", i)
                        end = len(text) if end < 0 else end
                        line = text[i:end]
                        i = end + 1
                        if (line.lstrip("\t") if dash else line) == name:
                            break
                bodies = []
        else:
            word = (word or "") + c
            i += 1
    if word is not None:
        words.append(word)
    yield words


def commits(command):
    """Say whether a shell command runs `git commit`."""
    for words in simple_commands(command):
        at = 0
        while at < len(words) and (words[at] in RESERVED or ASSIGNMENT.match(words[at])):
            at += 1
        if words[at:at + 1] != ["git"]:
            continue
        at += 1
        while at < len(words) and words[at].startswith("-"):
            at += 2 if words[at] in GIT_VALUE_OPTIONS else 1
        if words[at:at + 1] == ["commit"]:
            return True
    return False


def does_work_of(step, tool, given):
    """Say whether a call does the work of the step after `atdd`."""
    if step == "commit":
        command = given.get("command")
        return tool == "Bash" and isinstance(command, str) and commits(command)
    return tool == "Skill" and step == f"skill {given.get('skill')}"


def is_report(line):
    return line == "Flow: complete" or line.startswith("Flow: stopped at ") or line.startswith("Flow: task ")


def remove_old(folder):
    try:
        names = os.listdir(folder)
    except OSError:
        return
    for name in names:
        path = os.path.join(folder, name)
        try:
            if time.time() - os.path.getmtime(path) > OLD:
                os.remove(path)
        except OSError:
            pass


def read(data, folder, session):
    given = data.get("tool_input")
    command = given.get("command") if isinstance(given, dict) else None
    if data.get("tool_name") != "Bash" or not isinstance(command, str) or "steps.sh" not in command:
        return
    steps = steps_of(output_of(data.get("tool_response")))
    if len(steps) < 2:
        return
    remove_old(folder)
    with State(folder, session) as state:
        if state.data.get("past"):
            state.data["steps"] = steps
            state.save()
            return
        state.data = {
            "steps": steps,
            "line": f"Step 1 of {len(steps)}: interview. Next: {steps[1]}.",
            "rounds": 0,
            "round_at": 0.0,
        }
        state.save()


def text(data, folder, session):
    said = data.get("delta")
    if not isinstance(said, str) or not said:
        return
    message = data.get("message_id")
    with State(folder, session) as state:
        kept = state.data
        # A text can arrive in parts, and a part can end inside a line.
        tail = kept.get("tail", "") if isinstance(message, str) and kept.get("tail_of") == message else ""
        lines = (tail + said).split("\n")
        for raw in lines:
            line = raw.rstrip()
            if is_report(line):
                for key in ("line", "past", "next"):
                    kept.pop(key, None)
            elif line.startswith("Step 1 of "):
                kept.pop("line", None)
                kept.pop("next", None)
                kept["past"] = True
            elif ATDD_LINE.match(line):
                if kept.get("past") and not kept.get("next"):
                    kept.update(next=True, rounds=0, round_at=0.0)
            elif STEP_LINE.match(line):
                kept.pop("next", None)
        if data.get("final") is False and isinstance(message, str):
            kept["tail"], kept["tail_of"] = lines[-1], message
        else:
            kept.pop("tail", None)
            kept.pop("tail_of", None)
        state.save()


def reads_flow(tool, given):
    """Say whether a call reads the flow: a Bash call of steps.sh or of flow.sh."""
    command = given.get("command")
    return tool == "Bash" and isinstance(command, str) and ("steps.sh" in command or "flow.sh" in command)


def reason_for(kept, name, given):
    """Return the reason to refuse a call, or None when the call can run."""
    if kept.get("line"):
        return None if reads_flow(name, given) else reason_first(kept["line"])
    if kept.get("next"):
        step, line = step_after_atdd(kept.get("steps"))
        if step and does_work_of(step, name, given):
            return reason_next(line)
    return None


def reason_first(line):
    return (
        "The flow is read, and no text of your reply has shown the line of its first step. "
        "Write this line to the user as plain text, in a line of its own, without bold and without backticks:\n"
        f"{line}\n"
        "Then make this call again. "
        "Write the line of each later step in the same way before the work of that step. "
        "Calls that read the flow with steps.sh are not refused."
    )


def reason_next(line):
    return (
        "This call starts the step after `atdd`, and no text of your reply has shown the line of that step. "
        "When the atdd skill has not reached its report yet, finish it first. "
        "Then write this line to the user as plain text, in a line of its own, without bold and without backticks:\n"
        f"{line}\n"
        "Then make this call again."
    )


def tool(data, folder, session, started):
    state = State(folder, session)
    name = data.get("tool_name")
    given = data.get("tool_input")
    if not state.exists() or name not in TOOLS or not isinstance(given, dict):
        return
    if not reason_for(state.read(), name, given):
        return
    try:
        wait = float(os.environ.get("ATDD_KIT_LINES_WAIT", WAIT))
    except ValueError:
        wait = WAIT
    # The text with the line can arrive while this hook runs.
    while time.time() - started < wait:
        time.sleep(0.05)
        if not reason_for(state.read(), name, given):
            return
    with state:
        kept = state.data
        reason = reason_for(kept, name, given)
        if not reason:
            return
        if kept.get("rounds", 0) > 0 and started - kept.get("round_at", 0.0) < ROUND:
            pass
        elif kept.get("rounds", 0) >= ROUNDS:
            kept.pop("line", None)
            kept.pop("next", None)
            state.save()
            return
        else:
            kept["rounds"] = kept.get("rounds", 0) + 1
            kept["round_at"] = started
            state.save()
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))


def main():
    started = time.time()
    if len(sys.argv) != 3 or sys.argv[1] not in ("read", "text", "tool"):
        return
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return
    session = data.get("session_id") if isinstance(data, dict) else None
    # The ID becomes the name of a file.
    if not isinstance(session, str) or not re.fullmatch(r"[A-Za-z0-9_-]+", session):
        return
    folder = sys.argv[2]
    if sys.argv[1] == "read":
        read(data, folder, session)
    elif sys.argv[1] == "text":
        text(data, folder, session)
    else:
        tool(data, folder, session, started)


if __name__ == "__main__":
    try:
        main()
    except Exception:  # A hook that fails must not stop a tool call.
        pass
    sys.exit(0)
