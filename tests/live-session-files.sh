#!/usr/bin/env bash
# AC-9-1 of specs/skill-tests/spec.md: a skill test that exits by itself, with a
# pass or a failure, removes the files of each session whose ID it got, and the
# folder of the project when the folder holds no file after that.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"
trap remove_probes EXIT

# wrote <name> <number>: the run wrote that many files and folders of sessions.
wrote() {
  assert_eq "$1: the files and folders that the runs wrote" "$2" "$(wc -l < "$box/created" | tr -d ' ')"
}

# A test that passes.
new_probe
run_probe both p1 sess-one
assert_eq "pass: the exit code of the probe" 0 "$probe_rc"
wrote pass 2
assert_eq "pass: what is left of the session" "" "$(session_files sess-one)"
assert_no_file "pass: the folder of the project" "$store/p1"

# A test that fails.
new_probe
PROBE_FAIL=1 run_probe both p1 sess-one
assert_eq "failure: the exit code of the probe" 1 "$probe_rc"
wrote failure 2
assert_eq "failure: what is left of the session" "" "$(session_files sess-one)"
assert_no_file "failure: the folder of the project" "$store/p1"

# A test with two runs: each run is one session.
new_probe
run_probe both p1 sess-one sess-two
assert_eq "two runs: the exit code of the probe" 0 "$probe_rc"
wrote "two runs" 4
assert_eq "two runs: what is left of the first session" "" "$(session_files sess-one)"
assert_eq "two runs: what is left of the second session" "" "$(session_files sess-two)"
assert_no_file "two runs: the folder of the project" "$store/p1"

# The folder of the project holds the file of another session: the folder stays.
new_probe
mkdir -p "$store/p1"
printf 'another session\n' > "$store/p1/kept.jsonl"
run_probe both p1 sess-one
assert_eq "other file: the exit code of the probe" 0 "$probe_rc"
wrote "other file" 2
assert_eq "other file: what is left of the session" "" "$(session_files sess-one)"
assert_file "other file: the file of the other session" "$store/p1/kept.jsonl"

# The folder of the project holds only an empty folder: the folder of the project goes.
new_probe
mkdir -p "$store/p1/memory"
run_probe both p1 sess-one
assert_eq "empty folder: the exit code of the probe" 0 "$probe_rc"
wrote "empty folder" 2
assert_eq "empty folder: what is left of the session" "" "$(session_files sess-one)"
assert_no_file "empty folder: the folder of the project" "$store/p1"

# A folder in the folder of the project holds a file: the folder of the project stays.
new_probe
mkdir -p "$store/p1/memory"
printf 'a note\n' > "$store/p1/memory/note.md"
run_probe both p1 sess-one
assert_eq "file in a folder: the exit code of the probe" 0 "$probe_rc"
wrote "file in a folder" 2
assert_eq "file in a folder: what is left of the session" "" "$(session_files sess-one)"
assert_file "file in a folder: the file in the folder" "$store/p1/memory/note.md"

finish
