#!/usr/bin/env bash
# Regression test for the fix of issue 31 (AC-31-1 of specs/skill-tests/spec.md):
# after that fix, a run of `claude -p` that takes longer than ATDD_TEST_TIMEOUT
# seconds is still stopped, and the skill test still fails.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"

# stop_left: stop what the probe left, so that this test leaves nothing itself.
stop_left() {
  if [ -f "${box:-}/pgid" ]; then
    ps -axo pgid=,pid= | awk -v g="$(cat "$box/pgid")" '$1 == g { print $2 }' | xargs kill 2>/dev/null
  fi
  remove_probes
}
trap stop_left EXIT

new_probe
# A command in place of `claude` that prints nothing and runs for 30 seconds.
cat > "$box/bin/claude" <<'FAKE'
#!/usr/bin/env bash
exec sleep 30
FAKE
chmod +x "$box/bin/claude"

start="$(date +%s)"
PROBE_TIMEOUT=2 PROBE_WRAP="python3 $root/tests/helpers/own-group.py $box/pgid" run_probe none p1 sess-one
took=$(( $(date +%s) - start ))

assert_eq "the exit code of the probe" 1 "$probe_rc"
assert_contains "the probe reports the run" "$(cat "$box/out")" "did not end normally"
if [ "$took" -lt 20 ]; then pass; else fail "the run was not stopped after 2 seconds: the probe took $took seconds"; fi
assert_eq "the processes that the skill test left" "" "$(ps -axo pgid=,pid=,args= | awk -v g="$(cat "$box/pgid")" '$1 == g { $1 = ""; print }')"

finish
