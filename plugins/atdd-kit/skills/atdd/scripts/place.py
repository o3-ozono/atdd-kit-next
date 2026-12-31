#!/usr/bin/env python3
"""Keep the place of a page from going untold, and an approval from being
recorded before the user has answered. place.sh runs this file.

usage: place.py built|text|said|tool <state-folder>
       The event stands on standard input, as the JSON object that Claude Code
       passes to a hook.

built  After a Bash call. When the command holds page.py and the output holds
       the line "Page: <path>" of a page, the page waits for its place in the
       session from here on. The first such call of a session also stands for
       the last word of the user, because the message that started the skill
       came before the hooks.
text   For a text of the reply. A page whose place the text holds waits no
       longer: the path of its HTML file, or the address in its .url file.
said   For a prompt that starts a turn. It is the last word of the user from here
       on, unless Claude Code started the turn on its own.
tool   Before a call of Write, Edit, or Bash. A call of `record.sh approve` is
       refused when the spec file or its page was written after the last word of
       the user: nobody can have approved what they have not seen. While a page
       waits, a call that does not work on pages is refused, with the place in
       the reason.

The state folder holds one file for each session in which a page waits, and one
file for each session with the time of the last word of the user.
Every way out but a refusal prints nothing and exits with 0, so that Claude
Code runs the call when something is missing or unreadable.
"""
import fcntl
import hashlib
import json
import os
import re
import sys
import time

# Seconds for which `tool` looks for the text with the place before it refuses.
# In an interactive session, Claude Code starts the hook for the last line of a
# text and the hook for the tool call that follows it at the same time.
WAIT = 1.0
# Calls whose hooks start less than this many seconds after the hook of the
# first refused call of a round started belong to that round: the calls of one
# reply arrive together.
ROUND = 2.0
# Rounds of refusals for one build. After them the hook gives up, so that a
# session whose texts never reach it does not stop for good.
ROUNDS = 2
# Seconds after which the file of a session that never told the place is removed.
OLD = 24 * 60 * 60

# The start of a prompt that Claude Code writes when a background task ends.
NOTICE = "<task-notification>"
# A call of record.sh approve, also with the path of the script in a variable.
APPROVE = re.compile(r"""(?:record\.sh|\$\{?\w+\}?)["']?\s+approve(?=\s|$)""")

HASH = re.compile(r'<meta name="atdd-kit:spec-hash" content="([0-9a-f]+)">')


class State:
    """The pages that wait in one session, kept in a file under a lock."""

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
            return {"pages": {}, "rounds": 0, "round_at": 0.0}
        if not isinstance(data, dict) or not isinstance(data.get("pages"), dict):
            return {"pages": {}, "rounds": 0, "round_at": 0.0}
        return data

    def pages(self):
        return self.data["pages"]

    def save(self):
        """Write the state, or remove its files when no page waits."""
        if not self.data["pages"]:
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


def page_hash(path):
    """Return the hash of the spec file that page.py wrote into a page, or None."""
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            found = HASH.search(f.read())
    except OSError:
        return None
    return found.group(1) if found else None


def address_of(page):
    """Return the address in the .url file next to a page, or an empty text."""
    try:
        with open(os.path.splitext(page)[0] + ".url", encoding="utf-8", errors="replace") as f:
            return f.read().strip().splitlines()[0].strip()
    except (OSError, IndexError):
        return ""


def output_of(response):
    """Return the output of a Bash call from the result that Claude Code passes."""
    if isinstance(response, dict):
        return "\n".join(str(response.get(key) or "") for key in ("stdout", "stderr"))
    if isinstance(response, str):
        return response
    return ""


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


def roots_of(data):
    """Return the folders from which a path in a command can start."""
    return [r for r in (data.get("cwd"), os.environ.get("CLAUDE_PROJECT_DIR")) if isinstance(r, str) and r]


def word_file(folder, session):
    """Return the path of the file with the time of the last word of the user."""
    return os.path.join(folder, session + ".said")


def write_word(folder, session):
    os.makedirs(folder, mode=0o700, exist_ok=True)
    path = word_file(folder, session)
    tmp = f"{path}.{os.getpid()}"
    with open(tmp, "w", encoding="utf-8") as f:
        f.write(str(time.time_ns()))
    os.replace(tmp, path)


def last_word(folder, session):
    """Return the time of the last word of the user in nanoseconds, or None."""
    try:
        with open(word_file(folder, session), encoding="utf-8") as f:
            return int(f.read())
    except (OSError, ValueError):
        return None


def said(data, folder, session):
    prompt = data.get("prompt")
    if isinstance(prompt, str) and not prompt.lstrip().startswith(NOTICE):
        write_word(folder, session)


def built(data, folder, session):
    if last_word(folder, session) is None:
        remove_old(folder)
        write_word(folder, session)
    given = data.get("tool_input")
    command = given.get("command") if isinstance(given, dict) else None
    if data.get("tool_name") != "Bash" or not isinstance(command, str) or "page.py" not in command:
        return
    roots = roots_of(data)
    found = {}
    for printed in re.findall(r"^Page: (.+\.html)[ \t\r]*$", output_of(data.get("tool_response")), re.M):
        for root in roots:
            path = os.path.normpath(os.path.join(root, printed))
            spec = page_hash(path)
            if spec:
                found[path] = {"printed": printed, "spec": spec}
                break
    if not found:
        return
    remove_old(folder)
    with State(folder, session) as state:
        state.pages().update(found)
        state.data["rounds"] = 0
        state.data["round_at"] = 0.0
        state.save()


def text(data, folder, session):
    said = data.get("delta")
    state = State(folder, session)
    if not isinstance(said, str) or not said or not state.exists():
        return
    with state:
        pages = state.pages()
        for path in list(pages):
            address = address_of(path)
            if pages[path].get("printed", path) in said or path in said or (address and address in said):
                del pages[path]
        state.save()


def file_hash(path):
    try:
        with open(path, "rb") as f:
            return hashlib.sha256(f.read()).hexdigest()
    except OSError:
        return None


def works_on_pages(tool, given, pages):
    """Say whether a call translates, checks, publishes, or rebuilds a page."""
    if tool == "Bash":
        command = given.get("command")
        return isinstance(command, str) and ("page.py" in command or ".atdd-kit/page/" in command)
    path = given.get("file_path")
    if not isinstance(path, str):
        return True
    if ".atdd-kit" in path.replace("\\", "/").split("/"):
        return True
    spec = file_hash(path)
    return spec is not None and spec in {page.get("spec") for page in pages.values()}


def reason_for(pages):
    places = [address_of(path) or page.get("printed", path) for path, page in pages.items()]
    if len(places) == 1:
        what = f"its place: {places[0]}"
    else:
        what = "the place of each page: " + ", ".join(places)
    return (
        "The page of the ACs was built, and no text of your reply has told the user where it is. "
        f"Write one line of text to the user that holds {what} . Then make this call again. "
        "When the settings say `spec_page: artifact` and the page is not on a web page yet, "
        "put it there first and give its address. "
        "Calls that translate, check, publish, or rebuild the page are not refused."
    )


def specs_to_approve(command, roots):
    """Yield the root folder and the path of each spec file that a command approves."""
    if "record.sh" not in command or not APPROVE.search(command):
        return
    folders = [a or b or c for a, b, c in re.findall(r"""\bcd\s+(?:"([^"]+)"|'([^']+)'|([^\s"';&|)]+))""", command)]
    roots = roots + [os.path.join(root, folder) for root in roots for folder in folders]
    quoted = [a or b for a, b in re.findall(r""""([^"]+\.md)"|'([^']+\.md)'""", command)]
    for path in dict.fromkeys(quoted + re.findall(r"""[^\s"'=;&|<>()]+\.md""", command)):
        for root in roots:
            full = os.path.join(root, path)
            if os.path.isfile(full):
                yield os.path.realpath(root), os.path.realpath(full)
                break


def unseen(command, roots, word):
    """Return the place of the ACs when a command approves a spec file that was
    written, or whose page was built, after the last word of the user."""
    for root, spec in specs_to_approve(command, roots):
        name = os.path.relpath(spec, root)
        page = os.path.join(".atdd-kit", "page", os.path.splitext(name)[0].replace(os.sep, "__") + ".html")
        full = os.path.join(root, page)
        times = [os.stat(path).st_mtime_ns for path in (spec, full) if os.path.isfile(path)]
        if max(times) > word:
            if page_hash(full) == file_hash(spec):
                return address_of(full) or page
            return name
    return None


def refuse(reason):
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }))


def approves_too_early(data, folder, session):
    """Refuse an approval that no answer of the user can stand for, each time."""
    given = data.get("tool_input")
    command = given.get("command") if isinstance(given, dict) else None
    word = last_word(folder, session)
    if data.get("tool_name") != "Bash" or not isinstance(command, str) or word is None:
        return False
    place = unseen(command, roots_of(data), word)
    if place is None:
        return False
    refuse(
        "The user has not written since the spec file or its page was last changed, so there is no approval to record. "
        "End the turn now. Close your reply with the place of the ACs and one question: "
        f"whether the ACs and the BCs are right. The place is {place} . "
        "Write no test and no code before the answer. Record the approval in the turn that starts with it."
    )
    return True


def tool(data, folder, session, started):
    if approves_too_early(data, folder, session):
        return
    state = State(folder, session)
    name = data.get("tool_name")
    given = data.get("tool_input")
    if not state.exists() or name not in ("Write", "Edit", "Bash") or not isinstance(given, dict):
        return
    pages = state.read()["pages"]
    if not pages or works_on_pages(name, given, pages):
        return
    try:
        wait = float(os.environ.get("ATDD_KIT_PLACE_WAIT", WAIT))
    except ValueError:
        wait = WAIT
    # The text with the place can arrive while this hook runs.
    while time.time() - started < wait:
        time.sleep(0.05)
        if not state.exists():
            return
    with state:
        pages = state.pages()
        if not pages:
            return
        if state.data.get("rounds", 0) > 0 and started - state.data.get("round_at", 0.0) < ROUND:
            pass
        elif state.data.get("rounds", 0) >= ROUNDS:
            pages.clear()
            state.save()
            return
        else:
            state.data["rounds"] = state.data.get("rounds", 0) + 1
            state.data["round_at"] = started
            state.save()
        reason = reason_for(pages)
    refuse(reason)


def main():
    started = time.time()
    if len(sys.argv) != 3 or sys.argv[1] not in ("built", "text", "said", "tool"):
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
    if sys.argv[1] == "built":
        built(data, folder, session)
    elif sys.argv[1] == "text":
        text(data, folder, session)
    elif sys.argv[1] == "said":
        said(data, folder, session)
    else:
        tool(data, folder, session, started)


if __name__ == "__main__":
    try:
        main()
    except Exception:  # A hook that fails must not stop a tool call.
        pass
    sys.exit(0)
