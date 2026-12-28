# skill-tests

The tests whose names start with `skill-` run the atdd skill with `claude -p` on a sample project and judge the files and the transcript of the run.

## Assumptions

- A transcript is the file that `claude -p --output-format stream-json` writes. It holds one event in each line, as a JSON object.
- `tests/helpers/transcript.py` reads a transcript. `transcript.py events <file>` prints the tool calls of the main agent, `transcript.py steps <file>` prints its texts and its tool calls, and `transcript.py output <file>` prints the output of its Bash calls.
- Most events carry their content in the field `message`, which is a JSON object. Some events carry a text in `message`, such as the event that reports a refused permission.
- An event whose `message` is a text holds no text and no tool call of the main agent.

## Acceptance criteria

### 15-AC-1
IF a transcript holds one or more events whose `message` is a text, THEN `transcript.py events`, `transcript.py steps`, and `transcript.py output` SHALL each exit with 0 and print what they print for the same transcript with all those events removed.

Layer: E2E Test (command)
