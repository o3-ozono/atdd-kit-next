"""Run `claude` once with several messages of the user, one turn after another.

usage: turns.py <project> <folder for the results> <file with the messages> <seconds> -- <command>...

The file holds a JSON list of texts. The next message is sent when the turn of
the one before has ended, so the hooks that a skill registered stay in place, as
in an interactive session. After turn <n>, the folder holds turn-<n>.jsonl, the
transcript of that turn, and turn-<n>/, a copy of the project as the turn left it.
When the environment holds TURNS_BETWEEN, its value runs with `sh -c` in the
project after each turn but the last, after the copy is made and before the next
message is sent. TURN holds the number of the turn that ended. A test uses it to
change the project between two turns, as another person would.
Exits with 1 when a turn did not end before the time limit.
"""
import json
import os
import shutil
import subprocess
import sys
import threading


def main():
    project, results, messages_file, limit = sys.argv[1:5]
    command = sys.argv[sys.argv.index("--") + 1:]
    with open(messages_file, encoding="utf-8") as f:
        messages = json.load(f)
    process = subprocess.Popen(command, cwd=project, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                               text=True, encoding="utf-8", errors="replace")
    watchdog = threading.Timer(float(limit), process.kill)
    watchdog.daemon = True
    watchdog.start()

    def send(text):
        message = {"type": "user", "message": {"role": "user", "content": text}}
        process.stdin.write(json.dumps(message) + "\n")
        process.stdin.flush()

    turn = 1
    out = open(os.path.join(results, "turn-1.jsonl"), "w", encoding="utf-8")
    send(messages[0])
    for line in process.stdout:
        out.write(line)
        try:
            item = json.loads(line)
        except ValueError:
            continue
        if not isinstance(item, dict):
            continue
        if item.get("type") != "result":
            continue
        out.close()
        shutil.copytree(project, os.path.join(results, f"turn-{turn}"), symlinks=True)
        if turn == len(messages):
            break
        between = os.environ.get("TURNS_BETWEEN")
        if between:
            subprocess.run(["sh", "-c", between], cwd=project, env={**os.environ, "TURN": str(turn)}, check=False)
        turn += 1
        out = open(os.path.join(results, f"turn-{turn}.jsonl"), "w", encoding="utf-8")
        send(messages[turn - 1])
    done = out.closed and turn == len(messages)
    process.stdin.close()
    try:
        process.wait(timeout=30)
    except subprocess.TimeoutExpired:
        process.kill()
    watchdog.cancel()
    sys.exit(0 if done else 1)


if __name__ == "__main__":
    main()
