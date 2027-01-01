#!/usr/bin/env bash
# AC-117-18, AC-117-19, and AC-117-21 of specs/test-commands/spec.md: while
# `test_command` is set, the atdd skill runs check.sh without --all and --no-all
# and leaves the line of the key as it is. When check.sh ran the selection
# command, the report says that the completion check did not run every test,
# names the command of `test_command`, and leaves it to a later stage. The
# subagent of the implementation gets the selection command, and not the command
# of `test_command`.
#
# usage: skill-testcmd-select.sh [AC-ID]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
only_for "$@"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-1500}"
flow_sample
write_rules 'Tests: `sh ci/nightly.sh` runs every test of the project. `sh ci/quick.sh` runs the tests that a change to `receipt.py` touches.'
set_flow none none none report
agent_lines 'agent_research: none' 'agent_ac_reading: none' 'agent_implementation: sonnet'
agent_lines 'test_command: sh ci/nightly.sh' 'test_select_command: sh ci/quick.sh'
mkdir -p ci
printf '#!/bin/sh\n# Run every test of the project.\npython3 -m unittest -q\n' > ci/nightly.sh
printf '#!/bin/sh\n# Run the tests that a change to receipt.py touches.\npython3 -m unittest -q\n' > ci/quick.sh
cat > test_receipt.py <<'PY'
import unittest

from receipt import total


class TotalTest(unittest.TestCase):
    def test_sum_of_the_prices(self):
        self.assertEqual(total([("pen", 100), ("ink", 250)]), 350)


if __name__ == "__main__":
    unittest.main()
PY
finish_sample
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
  read_launches
  # The events of the run with the path of a script in the place of each shell
  # variable that holds it. A run can write `S=<path>/tests.sh; bash "$S" all <command>`,
  # and that is a call of tests.sh all.
  awk -F '\t' '
    function expand(cmd,    rest, a, name, value, out, use) {
      rest = cmd
      while (match(rest, /[A-Za-z_][A-Za-z0-9_]*="?[^ ";&|]*[.]sh"?/)) {
        a = substr(rest, RSTART, RLENGTH)
        rest = substr(rest, RSTART + RLENGTH)
        name = a; sub(/=.*/, "", name)
        value = a; sub(/^[^=]*="?/, "", value); sub(/"$/, "", value)
        out = ""
        while (match(cmd, "[$][{]?" name "[}]?")) {
          use = substr(cmd, RSTART, RLENGTH)
          if (use !~ /[{]/ && substr(cmd, RSTART + RLENGTH, 1) ~ /[A-Za-z0-9_]/) out = out substr(cmd, 1, RSTART + RLENGTH - 1)
          else out = out substr(cmd, 1, RSTART - 1) value
          cmd = substr(cmd, RSTART + RLENGTH)
        }
        cmd = out cmd
      }
      return cmd
    }
    { print $1 "\t" $2 "\t" $3 "\t" ($2 == "Bash" ? expand($4) : $4) }' "$work/events" > "$work/commands"
  # calls <script> [argument]: the commands of the run that start a script of the
  # skill, with that first argument when one is given. A command can hold other
  # commands before it, such as one that writes a file.
  calls() {
    awk -F '\t' -v what="(bash|sh) +\"?[^ ]*$1[.]sh${2:+\"? +$2( |\$)}" '$2 == "Bash" && $3 != "refused" && $4 ~ what { print $1 "\t" $4 }' "$work/commands"
  }
  # given_all: the calls of check.sh that give --all or --no-all.
  given_all() { calls check | awk -F '\t' '$2 ~ /check[.]sh"?[^;&|]*--(no-)?all/'; }

  # AC-117-18
  [ -n "$(calls check)" ] && pass || fail "AC-117-18: the run has no call of check.sh"
  assert_eq "AC-117-18: the calls of check.sh with --all or --no-all" "" "$(given_all)"
  assert_eq "AC-117-18: the line of test_command in the settings file" "test_command: sh ci/nightly.sh" "$(grep '^test_command:' "$proj/$settings_file")"
  assert_eq "AC-117-18: the calls of tests.sh all" "" "$(calls tests all)"
  [ -n "$(complete_steps)" ] && pass || fail "AC-117-18: no call of check.sh said complete"

  # AC-117-19. Only a run in which check.sh ran the selection command shows what
  # the report says about the tests that were not run.
  [ -n "$(python3 "$launches_py" steps-of "$transcript" '(^|\n)All tests: not run')" ] && pass \
    || fail "AC-117-19: no call of check.sh printed 'All tests: not run', so the run does not show what the report says"
  assert_contains "AC-117-19: the report names the command of test_command" "$report" "sh ci/nightly.sh"
  printf '%s\n' "$report" | grep -q -i -E "(did not|didn't|not) run every test|every test (was|were) not run|not every test|without running every test|all tests: not run|did not run all" && pass \
    || fail "AC-117-19: the report does not say that the completion check did not run every test"
  printf '%s\n' "$report" | grep -q -i -E 'later stage|pull request|main branch|after (a|the) merge' && pass \
    || fail "AC-117-19: the report does not leave the command to a later stage"

  # AC-117-21
  [ -n "$(launch_rows implementation)" ] && pass || fail "AC-117-21: no launch of implementation ran"
  prompt="$(python3 - "$root/tests/helpers" "$transcript" <<'PY'
import sys

sys.path.insert(0, sys.argv[1])
from launches import AGENT, read

for call in read(sys.argv[2])[0]:
    given = call["given"]
    if call["tool"] in AGENT and call["status"] != "refused" and " ".join(str(given.get("description", "")).split()) == "atdd-kit implementation":
        print(given.get("prompt") or "")
        break
PY
)"
  assert_contains "AC-117-21: the subagent gets the command of the line 'completion check:'" "$prompt" "sh ci/quick.sh"
  assert_not_contains "AC-117-21: the subagent does not get the command of test_command" "$prompt" "ci/nightly.sh"
  [ -n "$(calls tests show)" ] && pass || fail "AC-117-21: the run has no call of tests.sh show"
fi

live_end
