#!/usr/bin/env bash
# AC-118-7 of specs/failures-before/spec.md: a call of record.sh before that
# is not well-formed records nothing, runs no command, and exits with 2.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/testcmd.sh"
. "$root/tests/helpers/before.sh"

before_cart malformed

# bad <name> <argument>...: such a call of record.sh before is refused.
bad() {
  local name="$1"
  shift
  forget_runs
  run_before "$@"
  assert_eq "AC-118-7: $name: exit code" 2 "$code"
  assert_eq "AC-118-7: $name: the before records" 0 "$(before_records)"
  assert_eq "AC-118-7: $name: the runs of the command" 0 "$(old_runs)"
}

bad "no reason" "$spec" -- "$old"
bad "a reason of spaces" "$spec" "   " -- "$old"
bad "an empty reason" "$spec" "" -- "$old"
bad "a reason of two lines" "$spec" "only the owner
adds the price list" -- "$old"
bad "two arguments between the key and --" "$spec" "$reason" extra -- "$old"
bad "no --" "$spec" "$reason" "$old"
bad "an empty command" "$spec" "$reason" -- ""
bad "a command of spaces" "$spec" "$reason" -- "  "
bad "a command of two lines" "$spec" "$reason" -- "$old
$old"
bad "two arguments after --" "$spec" "$reason" -- "$old" extra
bad "no command" "$spec" "$reason" --
bad "a key alone" "$spec"

# The same call in the right form is recorded.
forget_runs
record_old
assert_eq "AC-118-7: the well-formed call: exit code" 0 "$code"
assert_eq "AC-118-7: the well-formed call: the before records" 1 "$(before_records)"

finish
