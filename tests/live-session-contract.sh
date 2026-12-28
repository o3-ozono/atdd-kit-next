#!/usr/bin/env bash
# BC-9-1 of specs/skill-tests/spec.md, checked with examples: after a skill test
# removed the files of the sessions whose IDs it got, no file of such a session
# is left, every other file under the folder where Claude Code keeps sessions is
# unchanged, and a folder of a project that still holds a file stays.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"
trap remove_probes EXIT

# neighbours <where>: files that belong to no session of the probe.
neighbours() {
  case "$1" in
    same | both)
      mkdir -p "$store/p1/kept-one/subagents"
      printf 'another session\n' > "$store/p1/kept-one.jsonl"
      printf 'its subagent\n' > "$store/p1/kept-one/subagents/agent.jsonl"
      ;;
  esac
  case "$1" in
    other | both)
      mkdir -p "$store/p2"
      printf 'a session of another project\n' > "$store/p2/kept-two.jsonl"
      ;;
  esac
}

for files in folder file both; do
  for where in none same other both; do
    for ids in "sess-one" "sess-one sess-two"; do
      for end in pass failure; do
        name="$files, neighbours $where, ids '$ids', $end"
        new_probe
        neighbours "$where"
        before="$(store_files)"
        if [ "$end" = failure ]; then
          PROBE_FAIL=1 run_probe "$files" p1 $ids
        else
          run_probe "$files" p1 $ids
        fi
        [ -s "$box/created" ] || fail "$name: the runs wrote no file of a session"
        # Postcondition
        for id in $ids; do
          assert_eq "$name: what is left of $id" "" "$(session_files "$id")"
        done
        # Invariant
        assert_eq "$name: the other files" "$before" "$(store_files)"
        case "$where" in
          same | both) [ -d "$store/p1" ] && pass || fail "$name: the folder of the project is gone" ;;
        esac
      done
    done
  done
done

# An ID that is no name of a file: nothing is a file of that session, so every
# file stays. The command writes no file for it.
for id in "../p2" ".." "." "*" "p2/kept-two"; do
  name="the ID '$id'"
  new_probe
  neighbours both
  before="$(store_files)"
  run_probe none p1 "$id"
  assert_eq "$name: the exit code of the probe" 0 "$probe_rc"
  assert_eq "$name: the other files" "$before" "$(store_files)"
  [ -d "$store/p1" ] && [ -d "$store/p2" ] && pass || fail "$name: a folder of a project is gone"
done

finish
