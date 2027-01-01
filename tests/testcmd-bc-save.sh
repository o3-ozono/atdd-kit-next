#!/usr/bin/env bash
# BC-117-1 of specs/test-commands/spec.md: after `tests.sh all` or `tests.sh
# select` saved an argument, the settings file holds exactly one line of the key,
# the value of the key is the argument, character for character, `tests.sh show`
# prints it, and every other line of the file is as it was, in the same order.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# start <state>: the settings file before the call.
start() {
  rm -rf .atdd-kit
  case "$1" in
    no-file) ;;
    empty) mkdir -p .atdd-kit && : > "$cfg" ;;
    other-lines) set_lines 'spec_language: en' '' '# The flow of the project' 'flow_until: merge  # with CI' ;;
    once) set_lines 'spec_language: en' 'test_command: old' 'test_select_command: old' 'flow_until: pr' ;;
    twice) set_lines 'test_select_command: a' 'test_command: a' 'spec_language: en' 'test_command: b' 'test_select_command: b' 'flow_until: pr' 'test_command: c' ;;
    comments)
      mkdir -p .atdd-kit
      {
        key_comment test_command 'sh ci/test.sh'
        echo
        key_comment test_select_command 'sh ci/changed.sh'
        echo
        echo 'spec_page: local'
      } > "$cfg"
      ;;
    look-alikes) set_lines '  test_command: indented' 'test_command_old: x' '# test_command: in a comment' 'my_test_select_command: y' 'team: blue' ;;
    no-newline) mkdir -p .atdd-kit && printf 'spec_page: local\nflow_issue: none' > "$cfg" ;;
  esac
}

new_cart bc
n=0
while IFS= read -r arg <&3; do
  for pair in 'all test_command' 'select test_select_command'; do
    sub="${pair%% *}"
    key="${pair##* }"
    for state in no-file empty other-lines once twice comments look-alikes no-newline; do
      n=$((n + 1))
      label="BC-117-1: $sub '$arg' from '$state'"
      start "$state"
      if [ -f "$cfg" ]; then other_lines "$key" "$cfg" > "$work/old"; else : > "$work/old"; fi
      run_tests_sh "$sub" "$arg"
      assert_eq "$label: exit code" 0 "$code"
      assert_eq "$label: the lines of the key" 1 "$(lines_of "$key")"
      assert_eq "$label: the line of the key" 1 "$(holds_line "$key: $arg")"
      assert_eq "$label: the other lines" "$(cat "$work/old")" "$(other_lines "$key" "$cfg")"
      run_tests_sh show
      assert_eq "$label: the line of tests.sh show" 1 "$(printf '%s\n' "$out" | grep -c -F -x -e "$key: $arg")"
    done
  done
done 3<<'ARGS'
make test
sh ci/test.sh --all
python3 -m unittest -q # every test
npm test -- --grep "a b"
echo 'a' && echo 'b'
'a' 'b'
"a" "b"
printf "%s\n" x \\ y \t
a: b: c
$HOME/bin/t && echo $? | tee "$TMPDIR/x"
make テスト
x
ARGS
assert_eq "BC-117-1: the examples" 192 "$n"

# The word none is a value of test_select_command alone.
start once
run_tests_sh select none
assert_eq "BC-117-1: select none: the line of the key" 1 "$(holds_line 'test_select_command: none')"
assert_eq "BC-117-1: select none: the lines of the key" 1 "$(lines_of test_select_command)"

finish
