# Helpers for the tests that run the atdd skill in a project that waits for the
# approval of the ACs and the BCs. Source assert.sh and live.sh first.
turns_py="$root/tests/helpers/turns.py"

discount_request="Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum. With 4 or fewer items the sum stays as it is. The number of items is the number of entries of the list. Prices are integers, and total returns the exact result without rounding, such as 40.5 for 5 items of 9."

# waiting_sample <last step>: a project with receipt.py, a decided flow that ends
# with the step, and settings that do not turn the wait off.
waiting_sample() {
  new_sample
  printf 'spec_language: en\nspec_page: none\npbt_library: none\nflow_before: none\nflow_after: none\nflow_issue: none\nflow_until: %s\n' "$1" > .atdd-kit/config.yml
  cat > receipt.py <<'PY'
"""Receipts of a small shop."""


def total(items):
    return sum(price for _, price in items)
PY
  cat > test_receipt.py <<'PY'
import unittest

from receipt import total


class TotalTest(unittest.TestCase):
    def test_total(self):
        self.assertEqual(total([("tea", 300), ("cake", 450)]), 750)


if __name__ == "__main__":
    unittest.main()
PY
  printf '# Rules\n\n- Run the tests with `python3 -m unittest`.\n- Commit on the current branch. Write the commit message in English.\n' > CLAUDE.md
  commit_sample
  sample_commit="$(git rev-parse HEAD)"
}

# run_turns <message>...: one session with the messages, one turn for each. Sets
# turns_ran to 1 when every turn ended. See use_turn.
run_turns() {
  python3 -c 'import json, sys; print(json.dumps(sys.argv[1:]))' "$@" > "$work/messages.json"
  mkdir -p "$work/turns"
  set --
  if [ -n "${question_tool:-}" ]; then set -- --mcp-config "$work/mcp.json" --allowedTools mcp__ask__ask_user; fi
  turns_ran=0
  if python3 "$turns_py" "$proj" "$work/turns" "$work/messages.json" "${ATDD_TEST_TIMEOUT:-1500}" -- \
    "$live_claude" -p --input-format stream-json --output-format stream-json --verbose --no-session-persistence \
    --plugin-dir "$plugin" --model "$live_model" --setting-sources project --strict-mcp-config \
    --permission-mode acceptEdits --allowedTools Read Write Edit Bash Glob Grep Skill Agent "$@" 2> "$work/stderr"; then
    turns_ran=1
  fi
  for live_file in "$work"/turns/turn-*.jsonl; do
    [ -f "$live_file" ] && cp "$live_file" "$live_cache/$live_name.$(basename "$live_file")"
  done
  if [ "$turns_ran" -eq 0 ]; then
    live_ran=0
    fail "the session did not end normally. Transcripts: $live_cache/$live_name.turn-*.jsonl"
    sed 's/^/    | /' "$work/stderr" >&2
  fi
}

# use_turn <n>: judge turn <n> from here on: its report, its steps, and $after,
# the project as the turn left it.
use_turn() {
  transcript="$live_cache/$live_name.turn-$1.jsonl"
  after="$work/turns/turn-$1"
  if report="$(python3 "$transcript_py" result "$transcript" 2>/dev/null)"; then
    live_ran=1
    python3 "$transcript_py" events "$transcript" > "$work/events"
    python3 "$transcript_py" steps "$transcript" > "$work/steps"
  else
    live_ran=0
    fail "turn $1 did not end normally. Transcript: $transcript"
  fi
}

# touched <project>: the files that differ from the commit of the sample, apart
# from the spec file and the files in .atdd-kit/ and docs/, in one line.
touched() {
  { git -C "$1" diff --name-only "$sample_commit"; git -C "$1" ls-files --others --exclude-standard; } \
    | sort -u | grep -vE '^(\.atdd-kit/|docs/|specs/[^/]+/spec\.md$)' | paste -sd ' ' -
}

# spec_in <project>: the path of the spec file from the root folder of the project.
spec_in() { (cd "$1" && ls specs/*/spec.md 2>/dev/null | head -n 1); }

# assert_asks <name> <project>: the report is an approval request, and the run
# left the code alone.
assert_asks() {
  asks_spec="$(spec_in "$2")"
  if [ -n "$asks_spec" ]; then
    assert_contains "$1: the report gives the path of the spec file" "$report" "$asks_spec"
  else
    fail "$1: the project has no spec file"
  fi
  assert_eq "$1: the question marks in the report" 1 "$(marks "$report")"
  assert_eq "$1: the files that the run touched next to the spec file" "" "$(touched "$2")"
}
