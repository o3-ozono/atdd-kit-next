#!/usr/bin/env bash
# AC-117-22 of specs/test-commands/spec.md: when the user asks the atdd skill to
# set the command for every test and the command for the selected tests, the
# skill saves them with `tests.sh all` and `tests.sh select`, shows the lines of
# `tests.sh show`, and does the work of no step of the flow.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
. "$root/tests/helpers/setup.sh"
live_begin

setup_sample
decided_flow
commit_sample
run_setup 'Set the command for every test of this project to `sh ci/nightly.sh`, and the command for the selected tests to `sh ci/quick.sh`.'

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
  assert_eq "AC-117-22: the line of test_command in the settings file" "test_command: sh ci/nightly.sh" "$(grep '^test_command:' "$proj/$settings_file")"
  assert_eq "AC-117-22: the line of test_select_command in the settings file" "test_select_command: sh ci/quick.sh" "$(grep '^test_select_command:' "$proj/$settings_file")"
  [ -n "$(calls tests all)" ] && pass || fail "AC-117-22: the run has no call of tests.sh all"
  [ -n "$(calls tests select)" ] && pass || fail "AC-117-22: the run has no call of tests.sh select"
  assert_eq "AC-117-22: the Write and Edit calls on the settings file" "0" "$(edits_of_settings)"
  for line in 'test_command: sh ci/nightly.sh' 'test_select_command: sh ci/quick.sh' 'completion check: sh ci/quick.sh'; do
    printf '%s\n' "$report" | sed 's/^[ `>*-]*//; s/[ `]*$//' | grep -q -F -x -e "$line" && pass \
      || fail "AC-117-22: the reply does not show the line '$line' of tests.sh show"
  done
  # The work of no step: the settings file is the only file that changed, and
  # the run made no branch and no commit.
  assert_eq "AC-117-22: the files that the run changed" " M .atdd-kit/config.yml" "$(written)"
  assert_eq "AC-117-22: the commits of the sample" 1 "$(git -C "$proj" rev-list --all --count)"
  assert_eq "AC-117-22: the branches of the sample" 1 "$(git -C "$proj" for-each-ref refs/heads | grep -c .)"
  assert_eq "AC-117-22: the other lines of the settings file" "$(git -C "$proj" show HEAD:.atdd-kit/config.yml)" "$(grep -v -e '^test_command:' -e '^test_select_command:' "$proj/$settings_file")"
fi

live_end
