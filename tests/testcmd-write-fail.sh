#!/usr/bin/env bash
# AC-117-6 of specs/test-commands/spec.md: when `tests.sh` cannot write the
# settings file, it says so on the standard error and exits with 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"

# A file stands where the folder of the settings belongs.
for sub in all select; do
  new_cart "no-folder-$sub"
  rm -rf .atdd-kit
  echo keep > .atdd-kit
  run_tests_sh "$sub" 'make test'
  assert_eq "AC-117-6: $sub, no folder: exit code" 2 "$code"
  has_line "AC-117-6: $sub, no folder: the standard error" "$err" "tests.sh:"
  assert_eq "AC-117-6: $sub, no folder: the standard output" "" "$out"
  assert_eq "AC-117-6: $sub, no folder: the file in its place" "keep" "$(cat .atdd-kit)"
done

# The settings file cannot be written. The user root writes every file, so this
# part needs another user.
if [ "$(id -u)" -ne 0 ]; then
  for sub in all select; do
    new_cart "read-only-$sub"
    set_lines 'flow_until: pr'
    cp "$cfg" "$work/before"
    chmod 444 "$cfg"
    run_tests_sh "$sub" 'make test'
    assert_eq "AC-117-6: $sub, read-only file: exit code" 2 "$code"
    has_line "AC-117-6: $sub, read-only file: the standard error" "$err" "tests.sh:"
    assert_eq "AC-117-6: $sub, read-only file: the standard output" "" "$out"
    assert_eq "AC-117-6: $sub, read-only file: the file" "$(cat "$work/before")" "$(cat "$cfg")"
    chmod 644 "$cfg"
  done
fi

finish
