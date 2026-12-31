# Helpers for the tests of the approval of the ACs and the BCs.
# Source assert.sh and cart.sh first.

# project_waits [line]...: write settings without the key spec_approval, and
# with the given lines. Such a project waits for the approval.
project_waits() {
  mkdir -p .atdd-kit
  printf '%s\n' 'spec_language: en' "$@" > .atdd-kit/config.yml
}

# project_goes_on: write settings that turn the wait off.
project_goes_on() { project_waits 'spec_approval: none'; }

# approve: run record.sh approve for the spec file. Sets approve_out and approve_code.
approve() {
  approve_out="$(bash "$record" approve "$spec" 2>&1)"
  approve_code=$?
}

# try <argument>...: run record.sh. Sets try_out and try_code.
try() {
  try_out="$(bash "$record" "$@" 2>&1)"
  try_code=$?
}

# assert_open <name>: the last call of try recorded nothing because the user has
# not approved the spec file. The number of records before it is in $records_before.
assert_open() {
  assert_eq "$1: exit code" 1 "$try_code"
  assert_contains "$1: the message" "$try_out" "not approved"
  assert_contains "$1: the command that records the approval" "$try_out" "approve '$spec'"
  assert_eq "$1: the number of records" "$records_before" "$(all_records)"
}

# drop_ac <n>: remove AC-<n>, the last AC of the spec file.
drop_ac() { sed "/^### AC-$1\$/,\$d" "$spec" > spec.new && mv spec.new "$spec"; }

# unapproved_rows: the IDs that check.sh named as not approved, in one line.
unapproved_rows() { printf '%s\n' "$out" | awk '/not approved/ { print $1 }' | sort -u | paste -sd ' ' -; }

# result: the line with the result of check.sh, without the number of problems.
result() { printf '%s\n' "$out" | sed -n 's/^\(Result: [a-z ]*[a-z]\).*/\1/p'; }
