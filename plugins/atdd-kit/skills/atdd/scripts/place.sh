#!/usr/bin/env bash
# The command of the hooks of the atdd skill. The skill builds the page of a
# spec file and then tells the user where the page is, before it writes the
# first test. These hooks refuse the tool calls between the build and that
# text, so that the place cannot be left out. They also refuse to record an
# approval of the ACs and the BCs that the user cannot have given yet. SKILL.md
# registers them for a session that runs the skill.
#
# usage: place.sh built|text|said|tool
#        The event stands on standard input, as Claude Code passes it to a hook.
#
#   built  after a Bash call: a page that page.py built waits for its place
#   text   for a text of the reply: a page whose place the text holds waits no longer
#   said   for a prompt that starts a turn: the time of the last word of the user
#   tool   before a call of Write, Edit, or Bash: refused while a page waits,
#          unless the call works on pages. A call of record.sh approve is refused
#          while the user has not written since the spec file or its page changed
#
# place.py holds the rules. This file ends early in the usual case, in which no
# page waits and nothing is approved, without starting Python. It always exits with 0, and it prints
# something only to refuse a call: a hook that fails must not stop a session.
#
#   ATDD_KIT_PYTHON      the command of Python 3 (default: python3)
#   ATDD_KIT_PLACE_DIR   the folder for the pages that wait and for the time of
#                        the last word of the user, with files for each session
#                        (default: a folder of the user in the folder for
#                        temporary files)
#   ATDD_KIT_PLACE_WAIT  seconds for which a tool call waits for the text with
#                        the place before it is refused (default: 1)
#   ATDD_KIT_PLACE_LOG   a file that gets one line with the first argument each
#                        time this command runs. A test reads it to see which
#                        events reached the command (default: no file)
dir="${ATDD_KIT_PLACE_DIR:-${TMPDIR:-/tmp}/atdd-kit-place-$(id -u)}"
py="${ATDD_KIT_PYTHON:-python3}"
rules="$(dirname "$0")/place.py"

if [ -n "${ATDD_KIT_PLACE_LOG:-}" ]; then
  printf '%s\n' "${1:-}" >>"$ATDD_KIT_PLACE_LOG" 2>/dev/null
fi

case "${1:-}" in
  built)
    input="$(cat)"
    session="$(printf '%s' "$input" | grep -oE '"session_id" *: *"[A-Za-z0-9_-]+"' | head -n 1 | sed 's/"$//; s/.*"//')"
    # The first call of a session stands for the last word of the user. After
    # that, only a call that ran page.py and printed the path of a page counts.
    if [ -z "$session" ] || [ -e "$dir/$session.said" ]; then
      case "$input" in *page.py*) ;; *) exit 0 ;; esac
      case "$input" in *'Page: '*) ;; *) exit 0 ;; esac
    fi
    command -v "$py" >/dev/null 2>&1 || exit 0
    printf '%s' "$input" | "$py" "$rules" built "$dir" 2>/dev/null
    ;;
  text | tool)
    input="$(cat)"
    # No page waits in any session, and the call approves nothing.
    if ! ls "$dir"/*.json >/dev/null 2>&1; then
      case "$1 $input" in tool*record.sh*approve*) ;; *) exit 0 ;; esac
    fi
    command -v "$py" >/dev/null 2>&1 || exit 0
    printf '%s' "$input" | "$py" "$rules" "$1" "$dir" 2>/dev/null
    ;;
  said)
    # Claude Code adds what this hook prints to the context, so it prints nothing.
    if ! command -v "$py" >/dev/null 2>&1; then
      cat >/dev/null
      exit 0
    fi
    "$py" "$rules" said "$dir" >/dev/null 2>&1
    ;;
  *)
    cat >/dev/null
    ;;
esac
exit 0
