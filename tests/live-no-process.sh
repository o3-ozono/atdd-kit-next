#!/usr/bin/env bash
# AC-31-1 of specs/skill-tests/spec.md: a skill test that exits by itself, with
# a pass or a failure, leaves none of its processes running.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"

# left: the processes of the process group of the last probe, one in each line.
left() {
  ps -axo pgid=,pid=,args= | awk -v g="$(cat "$box/pgid")" '$1 == g { $1 = ""; print }'
}

# stop_left: stop what the probes left, so that this test leaves nothing itself.
stop_left() {
  printf '%s\n' "${probe_boxes:-}" | while IFS= read -r b; do
    [ -f "$b/pgid" ] || continue
    ps -axo pgid=,pid= | awk -v g="$(cat "$b/pgid")" '$1 == g { print $2 }' | xargs kill 2>/dev/null
  done
  remove_probes
}
trap stop_left EXIT

# probe_in_group <id>...: run the probe in a process group of its own, with a
# time limit that is still running when the probe exits.
probe_in_group() {
  new_probe
  PROBE_TIMEOUT=60 PROBE_WRAP="python3 $root/tests/helpers/own-group.py $box/pgid" run_probe both p1 "$@"
}

# A test that passes.
probe_in_group sess-one
assert_eq "pass: the exit code of the probe" 0 "$probe_rc"
assert_eq "pass: the processes that the skill test left" "" "$(left)"

# A test that fails.
PROBE_FAIL=1 probe_in_group sess-one
assert_eq "failure: the exit code of the probe" 1 "$probe_rc"
assert_eq "failure: the processes that the skill test left" "" "$(left)"

# A test with two runs.
probe_in_group sess-one sess-two
assert_eq "two runs: the exit code of the probe" 0 "$probe_rc"
assert_eq "two runs: the processes that the skill test left" "" "$(left)"

finish
