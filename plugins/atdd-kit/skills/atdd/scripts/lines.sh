#!/usr/bin/env bash
# The command of the hooks for the flow. The atdd skill reads the flow with
# steps.sh and then writes the line of the first step to the user, before it
# does anything else. These hooks refuse the tool calls between the two, so
# that a run cannot go through its steps without a line. A run that takes up the
# work of an earlier run can still go from the first line straight to its merge,
# so the hooks also refuse the calls that do the work of a later step until the
# line of a later step is written. The step `atdd` makes many calls, and a run
# that comes to its end tends to leave out the line of the step after it. The
# hooks therefore refuse the call that does the work of that step until its
# line is written. SKILL.md registers the hooks for a session that runs the
# skill.
#
# usage: lines.sh read|text|tool
#        The event stands on standard input, as Claude Code passes it to a hook.
#
#   read   after a Bash call: when steps.sh printed the steps, the line of the
#          first step waits
#   text   for a text of the reply: a text that shows the line or a report ends
#          the wait. The line of the first step starts the wait for the line of
#          the second step, and the line of the step `atdd` starts the wait for
#          the line of the step after it
#   tool   before a call of Bash, Skill, Write, or Edit, or of the tool that
#          starts a subagent, which counts as the call of a skill when the
#          subagent runs one: refused while the line
#          of the first step waits, unless the call reads the flow, refused
#          while the line of the second step waits, when the call does the work
#          of a later step, and refused while the line of the step after `atdd`
#          waits, when the call does the work of that step
#
# lines.py holds the rules. This file ends early in the usual case, in which no
# line waits, without starting Python. It always exits with 0, and it prints
# something only to refuse a call: a hook that fails must not stop a session.
#
#   ATDD_KIT_PYTHON      the command of Python 3 (default: python3)
#   ATDD_KIT_LINES_DIR   the folder for the lines that wait, one file for each
#                        session (default: a folder of the user in the folder
#                        for temporary files)
#   ATDD_KIT_LINES_WAIT  seconds for which a tool call waits for the text with
#                        the line before it is refused (default: 1)
#   ATDD_KIT_LINES_LOG   a file that gets one line with the first argument each
#                        time this command runs. A test reads it to see which
#                        events reached the command (default: no file)
dir="${ATDD_KIT_LINES_DIR:-${TMPDIR:-/tmp}/atdd-kit-lines-$(id -u)}"
py="${ATDD_KIT_PYTHON:-python3}"
rules="$(dirname "$0")/lines.py"

if [ -n "${ATDD_KIT_LINES_LOG:-}" ]; then
  printf '%s\n' "${1:-}" >>"$ATDD_KIT_LINES_LOG" 2>/dev/null
fi

case "${1:-}" in
  read)
    input="$(cat)"
    # Only a call that ran steps.sh and printed the first step starts a wait.
    case "$input" in *steps.sh*) ;; *) exit 0 ;; esac
    case "$input" in *'1. interview'*) ;; *) exit 0 ;; esac
    command -v "$py" >/dev/null 2>&1 || exit 0
    printf '%s' "$input" | "$py" "$rules" read "$dir" 2>/dev/null
    ;;
  text | tool)
    # No session read the flow, or each one has ended with a report.
    if ! ls "$dir"/*.json >/dev/null 2>&1 || ! command -v "$py" >/dev/null 2>&1; then
      cat >/dev/null
      exit 0
    fi
    "$py" "$rules" "$1" "$dir" 2>/dev/null
    ;;
  *)
    cat >/dev/null
    ;;
esac
exit 0
