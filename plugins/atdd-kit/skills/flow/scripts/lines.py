#!/usr/bin/env python3
"""Keep the line of the first step of a flow from going unwritten. lines.sh runs this file.

usage: lines.py read|text|tool <state-folder>
       The event stands on standard input, as the JSON object that Claude Code
       passes to a hook.

read   After a Bash call. When the command holds steps.sh and the output holds
       the steps from the line "1. interview" on, the line of the first step
       waits in the session from here on.
text   For a text of the reply. A text with a line that starts with
       "Step 1 of " ends the wait, and the session is past its first step line
       until a text shows a report. A text that shows a report ends both.
tool   Before a call of Bash, Skill, Write, or Edit. While the line waits, a
       call that does not read the flow is refused, with the line in the reason.

The state folder holds one file for each session in which the line waits or
which is past its first step line.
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


class State:
    """What the hooks know about one session, kept in a file under a lock.

    line  the line that waits, while it waits
    past  true while the session is past its first step line
    tail  the unfinished last line of a text that goes on, with the ID of the text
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
            return
        state.data = {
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
                kept.pop("line", None)
                kept.pop("past", None)
            elif line.startswith("Step 1 of "):
                kept.pop("line", None)
                kept["past"] = True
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


def reason_for(line):
    return (
        "The flow is read, and no text of your reply has shown the line of its first step. "
        "Write this line to the user as plain text, in a line of its own, without bold and without backticks:\n"
        f"{line}\n"
        "Then make this call again. "
        "Write the line of each later step in the same way before the work of that step. "
        "Calls that read the flow with steps.sh are not refused."
    )


def tool(data, folder, session, started):
    state = State(folder, session)
    name = data.get("tool_name")
    given = data.get("tool_input")
    if not state.exists() or name not in TOOLS or not isinstance(given, dict):
        return
    if not state.read().get("line") or reads_flow(name, given):
        return
    try:
        wait = float(os.environ.get("ATDD_KIT_LINES_WAIT", WAIT))
    except ValueError:
        wait = WAIT
    # The text with the line can arrive while this hook runs.
    while time.time() - started < wait:
        time.sleep(0.05)
        if not state.read().get("line"):
            return
    with state:
        kept = state.data
        if not kept.get("line"):
            return
        if kept.get("rounds", 0) > 0 and started - kept.get("round_at", 0.0) < ROUND:
            pass
        elif kept.get("rounds", 0) >= ROUNDS:
            kept.pop("line", None)
            state.save()
            return
        else:
            kept["rounds"] = kept.get("rounds", 0) + 1
            kept["round_at"] = started
            state.save()
        reason = reason_for(kept["line"])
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
