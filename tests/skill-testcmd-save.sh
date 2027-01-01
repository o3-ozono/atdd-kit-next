#!/usr/bin/env bash
# AC-117-17 and AC-117-20 of specs/test-commands/spec.md: in a project that has a
# test command and no line of `test_command`, the atdd skill saves the command
# with `tests.sh all` before the completion check, runs check.sh without --all
# and --no-all, and names the key and the command in the report. When check.sh
# printed `Slow run:`, the report says so and names `test_select_command`.
#
# usage: skill-testcmd-save.sh [AC-ID]
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/flowskill.sh"
. "$root/tests/helpers/agentskill.sh"
only_for "$@"
live_begin

live_timeout="${ATDD_TEST_TIMEOUT:-1200}"
flow_sample
write_rules 'Tests: `sh ci/test.sh` runs every test of the project.'
set_flow none none none report
mkdir -p ci
# The command takes 2 seconds, and the limit for a slow run is 1 second here.
cat > ci/test.sh <<'SH'
#!/bin/sh
# Run every test of the project.
# Give the files of the last run time to close.
sleep 2
python3 -m unittest -q
SH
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
ATDD_KIT_SLOW_SECONDS=1
export ATDD_KIT_SLOW_SECONDS
run_flow "$discount_request"

if [ "$live_ran" -eq 1 ]; then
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
  saved="$(sed -n 's/^test_command:[ ]*//p' "$proj/$settings_file")"

  # AC-117-17
  assert_eq "AC-117-17: the lines of test_command in the settings file" 1 "$(grep -c '^test_command:' "$proj/$settings_file")"
  assert_contains "AC-117-17: the saved command is the test command of the project" "$saved" "ci/test.sh"
  [ -n "$(calls check)" ] && pass || fail "AC-117-17: the run has no call of check.sh"
  # The command is saved in an earlier step than the first call of check.sh, or
  # earlier in the same command.
  order="$(awk -F '\t' '
    $2 == "Bash" && $3 != "refused" {
      s = match($4, /(bash|sh) +"?[^ ]*tests[.]sh"? +all /) ? RSTART : 0
      c = match($4, /(bash|sh) +"?[^ ]*check[.]sh/) ? RSTART : 0
      if (s && (!c || s < c)) saved = 1
      if (c) { print (saved ? "saved first" : "check.sh first"); found = 1; exit }
    }
    END { if (!found) print "no call of check.sh" }' "$work/commands")"
  assert_eq "AC-117-17: tests.sh all runs before the completion check" "saved first" "$order"
  assert_eq "AC-117-17: the calls of check.sh with --all or --no-all" "" "$(given_all)"
  assert_eq "AC-117-17: the Write and Edit calls on the settings file" "0" "$(awk -F '\t' '($2 == "Write" || $2 == "Edit") && $4 ~ /config\.yml$/ { n++ } END { print n + 0 }' "$work/events")"
  [ -n "$(complete_steps)" ] && pass || fail "AC-117-17: no call of check.sh said complete"
  assert_contains "AC-117-17: the report names the key" "$report" "test_command"
  [ -n "$saved" ] && assert_contains "AC-117-17: the report names the saved command" "$report" "$saved"

  # AC-117-20. Only a run in which check.sh printed the line shows what the
  # report says about it.
  [ -n "$(python3 "$launches_py" steps-of "$transcript" '(^|\n)Slow run:')" ] && pass \
    || fail "AC-117-20: no call of check.sh printed a line 'Slow run:', so the run does not show what the report says"
  assert_contains "AC-117-20: the report names the key" "$report" "test_select_command"
  printf '%s\n' "$report" | grep -q -i -E 'longer|slow|more than|over the limit|exceed|above the limit' && pass \
    || fail "AC-117-20: the report does not say that the run of every test took longer than the limit"
  printf '%s\n' "$report" | grep -q -i -E 'limit' && pass || fail "AC-117-20: the report does not name the limit"
fi

live_end
