# Helpers for the tests of tests/helpers/live.sh. Source assert.sh first.
#
# A probe is a small skill test. It runs with a copy of the helpers, with a home
# folder of its own, and with a command in place of `claude` that writes the
# files of a session and prints a transcript. No test here calls `claude`.
#
# new_probe: create the box of one probe. Sets box, home, and store.
#   store is the folder where Claude Code keeps the folders of the projects.
new_probe() {
  box="$(mktemp -d)"
  # One folder in each line: a path may hold a space.
  probe_boxes="${probe_boxes:+$probe_boxes
}$box"
  home="$box/home"
  store="$home/.claude/projects"
  mkdir -p "$box/root/tests/helpers" "$box/root/plugins/atdd-kit" "$box/bin" "$store"
  cp "$root/tests/helpers/assert.sh" "$root/tests/helpers/live.sh" "$root/tests/helpers/transcript.py" "$box/root/tests/helpers/"
  printf 'a plugin for the probe\n' > "$box/root/plugins/atdd-kit/README.md"
  : > "$box/created"

  # The command that stands in for `claude -p`. Each call takes the next ID of
  # PROBE_IDS, writes the files of that session into the folder of the project
  # PROBE_PROJECT under PROBE_STORE, and prints a transcript that ends normally.
  cat > "$box/bin/claude" <<'FAKE'
#!/usr/bin/env bash
n="$(cat "$PROBE_BOX/count" 2>/dev/null || echo 0)"
n=$((n + 1))
echo "$n" > "$PROBE_BOX/count"
id="$(printf '%s\n' $PROBE_IDS | sed -n "${n}p")"
dir="$PROBE_STORE/$PROBE_PROJECT"
case "$PROBE_FILES" in
  folder | both)
    mkdir -p "$dir/$id/subagents"
    printf 'the work of a subagent\n' > "$dir/$id/subagents/agent.jsonl"
    echo "$dir/$id" >> "$PROBE_BOX/created"
    ;;
esac
case "$PROBE_FILES" in
  file | both)
    mkdir -p "$dir"
    printf 'the events of the session\n' > "$dir/$id.jsonl"
    echo "$dir/$id.jsonl" >> "$PROBE_BOX/created"
    ;;
esac
printf '{"type":"system","subtype":"init","session_id":"%s"}\n' "$id"
printf '{"type":"result","subtype":"success","is_error":false,"result":"done"}\n'
FAKE
  chmod +x "$box/bin/claude"

  # The probe: one run of the skill, a second run when PROBE_IDS holds two IDs,
  # and one failing check when PROBE_FAIL is set.
  cat > "$box/root/tests/skill-probe.sh" <<'PROBE'
#!/usr/bin/env bash
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin
new_sample
run_skill "do one thing"
[ "$live_ran" -eq 1 ] && pass
set -- $PROBE_IDS
if [ "$#" -ge 2 ]; then answer_skill "go on"; fi
[ -z "${PROBE_FAIL:-}" ] || fail "the probe fails on request"
live_end
PROBE
}

# run_probe <files> <project> <id>...: run the probe. files is folder, file,
# both, or none: what the command writes for each session. Sets probe_rc.
# PROBE_TIMEOUT is the time limit of a run in seconds (default: 5). PROBE_WRAP
# is a command that runs the probe, such as one that gives it a process group.
run_probe() {
  probe_files="$1"
  probe_project="$2"
  shift 2
  HOME="$home" ATDD_TEST_CLAUDE_BIN="$box/bin/claude" ATDD_TEST_TIMEOUT="${PROBE_TIMEOUT:-5}" ATDD_TEST_FRESH=1 \
    PROBE_BOX="$box" PROBE_STORE="$store" PROBE_IDS="$*" PROBE_PROJECT="$probe_project" PROBE_FILES="$probe_files" \
    ${PROBE_WRAP:-} bash "$box/root/tests/skill-probe.sh" > "$box/out" 2>&1
  probe_rc=$?
}

# store_files: every file under the store, with a hash of its content.
store_files() {
  (cd "$store" && find . -type f | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s %s\n' "$({ sha256sum 2>/dev/null || shasum -a 256; } < "$f" | cut -d ' ' -f 1)" "$f"
  done)
}

# session_files <id>: what is left of the files of a session, in any project.
session_files() {
  (cd "$store" && ls -d ./*/"$1" ./*/"$1.jsonl" 2>/dev/null)
}

# remove_probes: remove the folders that new_probe created, with everything
# inside them.
remove_probes() {
  local b
  printf '%s\n' "${probe_boxes:-}" | while IFS= read -r b; do
    [ -z "$b" ] || rm -rf "$b"
  done
}
