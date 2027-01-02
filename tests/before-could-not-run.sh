#!/usr/bin/env bash
# AC-118-21 of specs/failures-before/spec.md: a command that could not run
# in one of the runs, with the exit code 126 or 127, is not recorded.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

# refused <name>: the last call recorded nothing, because the command could not run.
refused() {
  assert_eq "AC-118-21: $1: exit code" 2 "$code"
  assert_contains "AC-118-21: $1: the message" "$out" "could not run"
  assert_eq "AC-118-21: $1: the before records" 0 "$(before_records)"
}

# No such command: the exit code 127 in the working tree.
before_cart no-command
run_before "$spec" "$reason" -- "no-such-command-of-this-test"
refused "a command that does not exist"

# A file that is not executable: the exit code 126 in the working tree.
before_cart not-executable
run_before "$spec" "$reason" -- "./all.sh"
refused "a file that is not executable"

# The script of the test is new in the working tree. It fails there, and the
# copy of the last commit does not hold it: the exit code 127 in the copy.
before_cart new-script
printf '#!/bin/sh\nexit 1\n' > tests/new-check.sh
chmod +x tests/new-check.sh
run_before "$spec" "$reason" -- "./tests/new-check.sh"
refused "a script that the last commit does not hold"

finish
