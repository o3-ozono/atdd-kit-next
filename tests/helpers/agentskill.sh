# Helpers for the tests of the subagents of the atdd skill, run with `claude -p`
# on a sample project. Source assert.sh, live.sh, and flowskill.sh or setup.sh first.
launches_py="$root/tests/helpers/launches.py"
agents="$plugin/skills/atdd/scripts/agents.sh"

# The verdict of a run also depends on these files, so add them to the key.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_without_agents/')"
live_key() {
  { live_key_without_agents; cat "$root/tests/helpers/agentskill.sh" "$root/tests/helpers/agents.sh" "$launches_py"; } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# only_for <AC-ID>...: with the ID of an AC as the argument of the test, the exit
# code tells the result of that AC alone, so that record.sh red records an AC
# only from a run in which its own check failed. A failure that names no AC
# counts for every AC. Call it before live_begin, with the arguments of the test.
only_for() {
  [ "$#" -eq 1 ] || return 0
  local text rc
  text="$(bash "$0" 2>&1)"
  rc=$?
  printf '%s\n' "$text"
  [ "$rc" -ne 0 ] || exit 0
  if printf '%s\n' "$text" | grep -q "FAIL: $1:"; then exit 1; fi
  if printf '%s\n' "$text" | grep -q 'FAIL: AC-'; then exit 0; fi
  exit 1
}

# The request of the tests that need a change of the behavior of a program. It
# leaves no open point.
discount_request='Add a discount to total(items) in receipt.py: when the order has 5 or more items, take 10 percent off the sum. With 4 or fewer items the sum stays as it is. The function returns the exact product, without rounding.'

# agent_lines <line>...: add lines with agent keys to the settings of the sample.
agent_lines() { printf '%s\n' "$@" >> "$settings_file"; }

# read_launches: read the subagents of the last run into $work/launches and
# $work/inner.
read_launches() {
  python3 "$launches_py" launches "$transcript" > "$work/launches"
  python3 "$launches_py" inner "$transcript" > "$work/inner"
}

# launch_rows <scene>: the launches of a scene that no hook refused.
launch_rows() { awk -F '\t' -v what="atdd-kit $1" '$2 != "refused" && $6 == what' "$work/launches"; }

# launch_field <scene> <n>: a field of the first launch of a scene that no hook
# refused: 1 is the step, 3 the step before its return, 4 the model.
launch_field() { launch_rows "$1" | head -n 1 | cut -f "$2"; }

# count <text>: the number of lines of the text that are not empty.
count() { printf '%s\n' "$1" | grep -c .; }

# red_steps: the steps of the last run in which record.sh recorded red.
red_steps() { python3 "$launches_py" steps-of "$transcript" '(^|\n)Recorded red for [AB]C-'; }

# recorded_by <step>: the IDs that record.sh had recorded as red up to a step.
recorded_by() {
  python3 - "$root/tests/helpers" "$transcript" "$1" <<'PY'
import re
import sys

sys.path.insert(0, sys.argv[1])
from launches import read

found = set()
for call in read(sys.argv[2])[0]:
    if call["n"] <= int(sys.argv[3]):
        found.update(re.findall(r"(?m)^Recorded red for ([AB]C-[0-9-]+)", call["output"]))
print("\n".join(sorted(found)))
PY
}

# spec_ids: the ID of each AC and each BC in the spec file of the sample.
spec_ids() { sed -n 's/^### \([AB]C-[0-9][0-9-]*\).*/\1/p' "$(spec_of_sample)" 2>/dev/null | sort -u; }

# script_calls_of_subagents: the calls of subagents that run record.sh or check.sh.
script_calls_of_subagents() {
  awk -F '\t' '$2 == "Bash" && $4 ~ /(record|check)[.]sh/ && $4 !~ /^(cat|less|head|tail|sed -n|grep|ls) /' "$work/inner"
}

# complete_steps: the steps of the last run in which check.sh said complete.
complete_steps() { python3 "$launches_py" steps-of "$transcript" '(^|\n)Result: complete'; }
