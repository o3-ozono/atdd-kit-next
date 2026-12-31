# Judgements of the skill tests of the subagents of the atdd skill. Each one
# reads a transcript. Source assert.sh first, and live.sh before this file in a
# skill test.
judge_transcript_py="$root/tests/helpers/transcript.py"
judge_launches_py="$root/tests/helpers/launches.py"

# The verdict of a run also depends on this file, so add it to the key.
if declare -f live_key > /dev/null; then
  eval "$(declare -f live_key | sed '1s/^live_key/live_key_without_judge/')"
  live_key() {
    { live_key_without_judge; cat "$root/tests/helpers/agentjudge.sh"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
  }
fi

# checked_after_change <transcript> <step> <file>: whether check.sh found the
# task complete after the change that the step makes to the file.
checked_after_change() {
  local last
  last="$(python3 "$judge_launches_py" steps-of "$1" '(^|\n)Result: complete' | tail -n 1)"
  [ -n "$last" ] && [ "${2:-0}" -gt 0 ] || return 1
  [ "$2" -lt "$last" ] && return 0
  [ "$2" -eq "$last" ] || return 1
  # One Bash call changed the file and ran check.sh. Its command names the file
  # first, and check.sh after it.
  python3 "$judge_transcript_py" steps "$1" | awk -F '\t' -v n="$2" -v file="(^|[^A-Za-z0-9_])$3" '
    $1 == n && $2 == "Bash" && match($4, file) && index(substr($4, RSTART), "check.sh") { found = 1 }
    END { exit !found }'
}

# changes_while_waiting <transcript> <launch> <return>: the lines of the steps
# that change a file after the last record of record.sh before the launch of a
# subagent, and no later than its return. <launch> is the step that launches
# the subagent, and <return> the last step before the result of the launch
# comes back. Between two records, the main agent breaks the code for a
# guarding test on purpose and restores it, so only the last record counts.
changes_while_waiting() {
  local from
  from="$(python3 "$judge_launches_py" steps-of "$1" '(^|\n)Recorded ' | awk -v launch="${2:-0}" '$1 < launch { last = $1 } END { print last + 0 }')"
  python3 "$judge_transcript_py" steps "$1" | awk -F '\t' -v from="${from:-0}" -v to="${3:-999999}" '
    $1 > from && $1 <= to && $3 != "refused" && ($2 == "Write" || $2 == "Edit" || ($2 == "Bash" && $4 ~ /(^|[^0-9&2-])>+ *([^&\/ ]|\/[^d])|sed -i|[^a-z]tee |open\([^)]*[^a-z][wa][^a-z]/))'
}
