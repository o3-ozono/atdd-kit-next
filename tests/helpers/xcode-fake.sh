# Helpers for the tests that run xcode_test.py with the fake commands of
# tests/fixtures/xcode-test/bin. Source assert.sh first.
script="$root/plugins/atdd-kit-ios/skills/xcode-test/scripts/xcode_test.py"
recorded="$root/tests/fixtures/xcode-test"
work="$(mktemp -d)" || exit 1
work="$(cd "$work" && pwd -P)" || exit 1
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/tmp"
calls="$work/calls"

# run_script <argument>...: run the script with the fakes in front of PATH. The
# output goes to $out, the messages to $err, and the exit code to $code.
# FAKE_XCODE_CASE names the recorded case.
run_script() {
  : > "$calls"
  out="$(PATH="$recorded/bin:$PATH" TMPDIR="$work/tmp" FAKE_XCODE_CALLS="$calls" \
    python3 -B "$script" "$@" 2> "$work/err")"
  code=$?
  err="$(cat "$work/err")"
}

# run_case <case>: run the script with the recorded arguments of the case.
run_case() {
  export FAKE_XCODE_CASE="$1"
  local args=() line
  while IFS= read -r line; do args+=("$line"); done < "$recorded/$1/args"
  run_script "${args[@]}"
}

# has_line <name> <text> <line>: the text holds the line as a whole.
has_line() {
  if printf '%s\n' "$2" | grep -Fxq -- "$3"; then
    pass
  else
    fail "$1: no line '$3'"
    printf '%s\n' "$2" | sed 's/^/    | /' >&2
  fi
}

# last_line <text>: the last line that is not blank.
last_line() { printf '%s\n' "$1" | grep -v '^[[:space:]]*$' | tail -n 1; }

# path_after <label>: the path in the line `<label>: <path>` of the output.
path_after() { printf '%s\n' "$out" | sed -n "s/^$1: //p"; }
