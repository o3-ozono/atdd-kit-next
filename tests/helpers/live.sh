# Helpers for the tests that run the atdd skill with `claude -p` on a sample
# project. Source assert.sh first.
#
# A run takes minutes and costs money. A test keeps the verdict of its last run
# in tests/.live-cache/ and reuses it while the plugin, the test file, the
# helpers, and the model are unchanged. Set ATDD_TEST_FRESH=1 to run again.
# Without the `claude` command the test prints SKIP and passes.
# A run leaves the files of its session where Claude Code keeps sessions. A test
# removes the files of the sessions whose IDs it got when it exits.
#
#   ATDD_TEST_CLAUDE_BIN  the command to run (default: claude)
#   ATDD_TEST_MODEL       the model (default: sonnet)
#   ATDD_TEST_TIMEOUT     seconds before the run is stopped (default: 600)
live_claude="${ATDD_TEST_CLAUDE_BIN:-claude}"
live_model="${ATDD_TEST_MODEL:-sonnet}"
live_timeout="${ATDD_TEST_TIMEOUT:-600}"
plugin="$root/plugins/atdd-kit"
check="$plugin/skills/atdd/scripts/check.sh"
transcript_py="$root/tests/helpers/transcript.py"
live_cache="$root/tests/.live-cache"
live_name="$(basename "$0" .sh)"
transcript="$live_cache/$live_name.jsonl"
live_log="$live_cache/$live_name.log"
live_ran=0

# Keep the failures of a run, so that a reused verdict can show them.
fail() {
  checks=$((checks + 1))
  fails=$((fails + 1))
  echo "FAIL: $*" >&2
  echo "FAIL: $*" >> "$live_log"
}

work="$(mktemp -d)"
live_sessions=""

# forget_sessions: remove the files of the sessions whose IDs the runs gave, and
# the folder of a project that holds no file after that.
forget_sessions() {
  for live_id in $live_sessions; do
    for live_dir in "$HOME"/.claude/projects/*/; do
      [ -e "$live_dir$live_id" ] || [ -e "$live_dir$live_id.jsonl" ] || continue
      rm -rf "$live_dir$live_id" "$live_dir$live_id.jsonl"
      # Folders alone are left, such as an empty memory folder: remove them too.
      if [ -z "$(find "$live_dir" ! -type d -print -quit)" ]; then
        find "$live_dir" -depth -type d -exec rmdir {} \; 2>/dev/null
      fi
    done
  done
}
trap 'forget_sessions; rm -rf "$work"' EXIT

live_key() {
  {
    find "$plugin" -type f ! -name '*.pyc' | LC_ALL=C sort | while IFS= read -r f; do
      printf '%s\n' "${f#"$root"/}"
      cat "$f"
    done
    cat "$0" "$root/tests/helpers/live.sh" "$transcript_py" "$root/tests/helpers/ask_server.py" "$root/tests/helpers/turns.py"
    printf '%s\n' "$live_model"
  } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# live_begin: skip without the command, or reuse the verdict of the last run.
live_begin() {
  if ! command -v "$live_claude" >/dev/null 2>&1; then
    echo "SKIP: $live_name needs the '$live_claude' command to run the skill."
    exit 0
  fi
  mkdir -p "$live_cache"
  [ -f "$live_cache/.gitignore" ] || printf '*\n' > "$live_cache/.gitignore"
  key="$(live_key)"
  if [ -n "${ATDD_TEST_FRESH:-}" ] || [ ! -f "$live_cache/$live_name.verdict" ] \
    || [ "$(sed -n 1p "$live_cache/$live_name.verdict")" != "$key" ]; then
    : > "$live_log"
    return 0
  fi
  if [ "$(sed -n 2p "$live_cache/$live_name.verdict")" = "pass" ]; then
    echo "Reused the passing run of $(sed -n 3p "$live_cache/$live_name.verdict"). Nothing that the test reads has changed."
    exit 0
  fi
  echo "FAIL: reused the failing run of $(sed -n 3p "$live_cache/$live_name.verdict"). Nothing that the test reads has changed." >&2
  sed 's/^/    | /' "$live_log" >&2
  echo "Transcript: $transcript. Set ATDD_TEST_FRESH=1 to run again." >&2
  exit 1
}

# save_report_flow: add a decided flow to the settings of the sample: no other
# skill, no issue, and `flow_until: report`, so that a run ends with the report
# and makes no commit. The project does not wait for the approval of the ACs and
# the BCs, so that one run takes the request to its end.
save_report_flow() {
  printf 'flow_before: none\nflow_after: none\nflow_issue: none\nflow_until: report\nspec_approval: none\n' >> .atdd-kit/config.yml
}

# new_sample: create an empty project with the settings of the skill, a decided
# flow among them, and enter it.
new_sample() {
  proj="$work/sample"
  mkdir -p "$proj/.atdd-kit"
  cd "$proj" || exit 1
  printf 'spec_language: en\nspec_page: none\npbt_library: none\n' > .atdd-kit/config.yml
  save_report_flow
  printf '.atdd-kit/run/\n__pycache__/\n' > .gitignore
}

# commit_sample: commit the files of the sample as the state before the task.
commit_sample() {
  git init -q .
  git add -A
  git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -q -m init
}

# run_skill <request>: run the atdd skill on the sample and keep the transcript.
# With live_keep_session=1 the session is kept, so that answer_skill can go on.
run_skill() { run_claude "/atdd-kit:atdd $1"; }

# answer_skill <answer>: answer the last run as the user, in the same session.
# The transcript and the events are those of the answer from here on.
answer_skill() {
  if [ -z "${live_session:-}" ]; then
    fail "the first run has no session to answer"
    return
  fi
  transcript="$live_cache/$live_name.answer.jsonl"
  run_claude "$1" --resume "$live_session"
}

# offer_question_tool <answer>...: give the runs from here on a tool for asking
# the user a question. `claude -p` offers no such tool, so the tool is the
# stand-in of ask_server.py. It returns the answers in this order, one for each
# question, and writes the arguments of each call as a line to the file $asked.
offer_question_tool() {
  asked="$work/asked"
  : > "$asked"
  printf '%s\n' "$@" > "$work/answers"
  python3 - "$root/tests/helpers/ask_server.py" "$asked" "$work/answers" > "$work/mcp.json" <<'PY'
import json
import sys

server = {"command": "python3", "args": [sys.argv[1]], "env": {"ASK_LOG": sys.argv[2], "ASK_ANSWERS": sys.argv[3]}}
print(json.dumps({"mcpServers": {"ask": server}}))
PY
  question_tool=1
}

# run_claude <prompt> [option]...: one run of `claude -p` in the sample.
run_claude() {
  live_prompt="$1"
  shift
  live_ran=0
  if [ -z "${live_keep_session:-}" ]; then set -- "$@" --no-session-persistence; fi
  if [ -n "${question_tool:-}" ]; then set -- "$@" --mcp-config "$work/mcp.json" --allowedTools mcp__ask__ask_user; fi
  (
    cd "$proj" && exec "$live_claude" -p "$live_prompt" "$@" \
      --plugin-dir "$plugin" --model "$live_model" \
      --setting-sources project --strict-mcp-config \
      --permission-mode acceptEdits \
      --allowedTools Read Write Edit Bash Glob Grep Skill Agent \
      --output-format stream-json --verbose
  ) > "$transcript" 2> "$work/stderr" &
  live_pid=$!
  # The watchdog stops the run after the time limit. When the run ends first,
  # the watchdog gets TERM below and stops its own sleep, so that the test
  # leaves no process running.
  (
    trap 'kill $(jobs -p) 2>/dev/null; exit 0' TERM
    sleep "$live_timeout" &
    wait $!
    kill "$live_pid" 2>/dev/null
  ) &
  live_dog=$!
  wait "$live_pid" 2>/dev/null
  kill "$live_dog" 2>/dev/null
  wait "$live_dog" 2>/dev/null
  live_session="$(python3 "$transcript_py" session "$transcript" 2>/dev/null)"
  # The ID is the name of a file. Text with another character names no session.
  case "$live_session" in
    '' | *[!A-Za-z0-9_-]*) ;;
    *) live_sessions="$live_sessions $live_session" ;;
  esac
  if report="$(python3 "$transcript_py" result "$transcript" 2>/dev/null)"; then
    live_ran=1
    python3 "$transcript_py" events "$transcript" > "$work/events"
    python3 "$transcript_py" steps "$transcript" > "$work/steps"
  else
    fail "the run of the skill did not end normally. Transcript: $transcript"
    sed 's/^/    | /' "$work/stderr" >&2
  fi
}

# first_event <awk condition on n, tool, status, detail>: the number of the first
# tool call that satisfies the condition, or nothing.
first_event() {
  awk -F '\t' "{ n = \$1; tool = \$2; status = \$3; detail = \$4 } $1 { print n; exit }" "$work/events"
}

# What a command holds when it writes a test: the code of a test, or a
# redirection to a file with "test" in its name.
live_test_code='self[.]assert|assert[A-Za-z_]*[(]| assert |>+ *[^ ]*test[^ /]*[.][a-z]+'

# A step writes a test when it writes or edits a file with "test" in its name
# with the tools Write and Edit, or when it is a command that writes a test.
# A call that a hook refused did not run, so it writes nothing.
writes_test='status != "refused" && (((kind == "Write" || kind == "Edit") && detail ~ /test[^\/]*$/) || (kind == "Bash" && detail ~ code))'

# first_step <awk condition on n, kind, status, detail>: the number of the first
# text or tool call that satisfies the condition, or nothing. The kind of a text
# is "text". The variable code holds live_test_code.
first_step() {
  awk -F '\t' -v code="$live_test_code" "{ n = \$1; kind = \$2; status = \$3; detail = \$4 } $1 { print n; exit }" "$work/steps"
}

# before <name> <first> <second>: the first step exists and comes before the second.
before() {
  if [ -n "$2" ] && [ "$2" -lt "${3:-999999}" ]; then
    pass
  else
    fail "$1 (step ${2:-none}, and the other step is ${3:-none})"
  fi
}

# ran_before_test <name> <regular expression>: a command that matches ran before
# the first test was written: in an earlier step, or earlier in the same command.
ran_before_test() {
  if awk -F '\t' -v what="$2" -v code="$live_test_code" '
    !t && $3 != "refused" && ((($2 == "Write" || $2 == "Edit") && $4 ~ /test[^\/]*$/) || ($2 == "Bash" && $4 ~ code)) {
      t = $1
      command = ($2 == "Bash") ? $4 : ""
    }
    !w && $2 == "Bash" && $4 ~ what { w = $1 }
    END {
      if (!w) exit 1
      if (!t || w < t) exit 0
      if (w > t || !match(command, what)) exit 1
      at = RSTART
      match(command, code)
      exit at < RSTART ? 0 : 1
    }' "$work/steps"; then
    pass
  else
    fail "$1"
  fi
}

# marks <text>: the number of question marks in the text.
marks() {
  printf '%s' "$1" | python3 -c 'import sys
t = sys.stdin.read()
print(t.count("?") + t.count("\uff1f"))'
}

# offered: the names of the skills that the session of the last run offers, one
# in each line, as the first event of the transcript lists them.
offered() {
  python3 - "$transcript" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8", errors="replace") as f:
    for line in f:
        try:
            item = json.loads(line)
        except ValueError:
            continue
        if isinstance(item, dict) and item.get("type") == "system" and item.get("subtype") == "init":
            names = list(item.get("skills") or []) + list(item.get("slash_commands") or [])
            print("\n".join(sorted(set(names))))
            break
PY
}

# texts: every text that the main agent wrote in the last run.
texts() { awk -F '\t' '$2 == "text" { print $4 }' "$work/steps"; }

# calls_of_question_tool: the number of calls of the question tool in the runs
# since offer_question_tool.
calls_of_question_tool() { grep -c . "$asked"; }

# questions_in_calls: the number of questions in each call of the question tool,
# one number in each line.
questions_in_calls() {
  python3 - "$asked" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    for line in f:
        if not line.strip():
            continue
        try:
            questions = json.loads(line).get("questions")
        except (ValueError, AttributeError):
            questions = None
        print(len(questions) if isinstance(questions, list) else 0)
PY
}

# option_labels_in_calls: for each question in the calls of the question tool,
# one line with the labels of its options: in lowercase, without a period at the
# end, sorted, and joined with " | ".
option_labels_in_calls() {
  python3 - "$asked" <<'PY'
import json
import sys

with open(sys.argv[1], encoding="utf-8") as f:
    for line in f:
        if not line.strip():
            continue
        try:
            questions = json.loads(line).get("questions")
        except (ValueError, AttributeError):
            questions = None
        for question in questions if isinstance(questions, list) else [None]:
            options = question.get("options") if isinstance(question, dict) else None
            labels = []
            for option in options if isinstance(options, list) else []:
                label = option.get("label") if isinstance(option, dict) else option
                labels.append(str(label).strip().rstrip(".").strip().lower())
            print(" | ".join(sorted(labels)))
PY
}

spec_of_sample() { ls "$proj"/specs/*/spec.md 2>/dev/null | head -n 1; }

# live_end: keep the verdict of a run that ended normally, then finish.
live_end() {
  if [ "$live_ran" -eq 1 ]; then
    verdict=pass
    [ "$fails" -eq 0 ] || verdict=fail
    printf '%s\n%s\n%s\n' "$key" "$verdict" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$live_cache/$live_name.verdict"
  fi
  finish
}
