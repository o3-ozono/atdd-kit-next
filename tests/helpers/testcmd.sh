# Helpers for the tests of tests.sh, and of check.sh when it chooses the command
# from the settings. Source assert.sh and cart.sh first: cart.sh gives the
# project, $work, $record, $check, and $spec.
tests_sh="$root/plugins/atdd-kit/skills/atdd/scripts/tests.sh"
cfg=".atdd-kit/config.yml"

# run_tests_sh <argument>... / run_chosen <argument>...: run tests.sh or check.sh
# in the project. Keep the standard output in out, the standard error in err,
# and the exit code in code.
run_tests_sh() { run_split "$tests_sh" "$@"; }
run_chosen() { run_split "$check" "$@"; }
run_split() {
  bash "$@" > "$work/stdout" 2> "$work/stderr"
  code=$?
  out="$(cat "$work/stdout")"
  err="$(cat "$work/stderr")"
}

# set_lines <line>...: add lines to the settings file of the project.
set_lines() {
  mkdir -p .atdd-kit
  printf '%s\n' "$@" >> "$cfg"
}

# lines_of <key>: the number of lines of the settings file that start with the
# key and a colon.
lines_of() { awk -v key="$1:" 'index($0, key) == 1 { n++ } END { print n + 0 }' "$cfg"; }

# holds_line <line>: the number of lines of the settings file that are this line.
holds_line() { grep -c -F -x -e "$1" "$cfg"; }

# other_lines <key> <file>: the lines of a file that are no line of the key.
other_lines() { awk -v key="$1:" 'index($0, key) != 1' "$2"; }

# key_comment <key> <example>: the comment of a key, in the form of examples.sh.
key_comment() {
  printf '# %s: what the key means.\n#   Values: a command\n#   Default: no default\n#   Example: %s: %s\n' "$1" "$1" "$2"
}

# line_below_comment <key>: the line directly below the comment of a key.
line_below_comment() {
  awk -v key="$1" 'found { print; exit } index($0, "#   Example: " key ": ") == 1 { found = 1 }' "$cfg"
}

# has_line <name> <text> <start>: a line of the text starts with these characters.
has_line() {
  if printf '%s\n' "$2" | grep -q -F -e "$3" && printf '%s\n' "$2" | awk -v s="$3" 'index($0, s) == 1 { found = 1 } END { exit !found }'; then
    pass
  else
    fail "$1: no line starts with '$3'"
    printf '%s\n' "$2" | sed 's/^/    | /' >&2
  fi
}

# no_line <name> <text> <start>: no line of the text starts with these characters.
no_line() {
  if printf '%s\n' "$2" | awk -v s="$3" 'index($0, s) == 1 { found = 1 } END { exit !found }'; then
    fail "$1: a line starts with '$3'"
    printf '%s\n' "$2" | sed 's/^/    | /' >&2
  else
    pass
  fi
}

# line_with <text> <start>: the first line of the text that starts with these characters.
line_with() { printf '%s\n' "$1" | awk -v s="$2" 'index($0, s) == 1 { print; exit }'; }

# counted_commands: write the commands every.sh, select.sh, and other.sh. Each
# adds a line to <name>.log, sleeps for the seconds in <name>.wait when that file
# exists, and exits with the code in <name>.rc, or with 0 without that file.
counted_commands() {
  local name
  for name in every select other; do
    printf 'echo run >> %s.log\n[ ! -f %s.wait ] || sleep "$(cat %s.wait)"\n[ ! -f %s.rc ] || exit "$(cat %s.rc)"\n' \
      "$name" "$name" "$name" "$name" "$name" > "$name.sh"
  done
}

# runs_of <name>: how many times a counted command, or the test of AC-1 with the
# name ac, ran.
runs_of() { if [ -f "$1.log" ]; then grep -c run "$1.log"; else echo 0; fi; }

# verified_cart <name>: a project whose AC-1 was recorded as red and passes now.
# The test of AC-1 adds a line to ac.log each time it runs.
verified_cart() {
  new_cart "$1"
  add_ac 1
  printf '# AC-1 shows 1\necho run >> ac.log\n[ -f impl-1 ] || exit 1\n' > tests/one.test.sh
  red 1 tests/one.test.sh
  : > impl-1
  rm -f ac.log
  counted_commands
}
