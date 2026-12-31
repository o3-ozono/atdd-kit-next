#!/usr/bin/env bash
# Test record.sh of the atdd skill: it runs a test command and records the result
# only when the result is the expected one.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
record="$root/plugins/atdd-kit/skills/atdd/scripts/record.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Create a project with one spec file and one test for each of AC-1 and AC-2.
# A test passes when the file impl-<id> exists.
new_project() {
  proj="$work/$1"
  mkdir -p "$proj/specs/cart" "$proj/tests" "$proj/.atdd-kit"
  cd "$proj" || exit 1
  # The project does not wait for the approval of the ACs.
  printf 'spec_approval: none\n' > .atdd-kit/config.yml
  cat > specs/cart/spec.md <<'SPEC'
# Cart

## Acceptance criteria

### AC-1
WHEN the user adds an item, the system SHALL show the total.

### AC-2
IF the stock is short, THEN the system SHALL reject the addition.

## Behavior contracts

### BC-1 add an item
- Postcondition: the total equals the sum of the prices.
SPEC
  printf '# AC-1 shows the total\n[ -f impl-ac1 ]\n' > tests/ac1.test.sh
  printf '# AC-2 rejects the addition\n[ -f impl-ac2 ]\n' > tests/ac2.test.sh
  printf '# no ID here\n[ -f impl-ac1 ]\n' > tests/unnamed.test.sh
  records="$proj/.atdd-kit/run/specs__cart__spec.md.records"
}

run() {
  out="$(bash "$record" "$@" 2>&1)"
  code=$?
}

# A failing test is recorded as red.
new_project red-ok
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code for a failing test" 0 "$code"
assert_file "red: record file" "$records"
content="$(cat "$records" 2>/dev/null)"
assert_contains "red: record line" "$content" "$(printf 'record\tred\tAC-1\t')"
assert_contains "red: command line" "$content" "$(printf 'cmd\tsh tests/ac1.test.sh')"
assert_contains "red: file line" "$content" "$(printf '\ttests/ac1.test.sh')"
assert_file "red: the run directory ignores itself" "$proj/.atdd-kit/run/.gitignore"

# A passing test is not red, and nothing is recorded.
new_project red-pass
touch impl-ac1
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code for a passing test" 1 "$code"
assert_contains "red: message for a passing test" "$out" "not red"
assert_no_file "red: no record for a passing test" "$records"

# A command that cannot run is an error, not red.
new_project red-cannot-run
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'no-such-command-xyz tests/ac1.test.sh'
assert_eq "red: exit code when the command cannot run" 2 "$code"
assert_no_file "red: no record when the command cannot run" "$records"

# The ID must be in the spec file.
new_project red-unknown-id
run red specs/cart/spec.md AC-9 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code for an unknown ID" 2 "$code"
assert_contains "red: message for an unknown ID" "$out" "AC-9"
assert_no_file "red: no record for an unknown ID" "$records"

# One of the test files must name the ID.
new_project red-unnamed
run red specs/cart/spec.md AC-1 tests/unnamed.test.sh -- 'sh tests/unnamed.test.sh'
assert_eq "red: exit code when no test file names the ID" 2 "$code"
assert_no_file "red: no record when no test file names the ID" "$records"

# AC-1 in a test file does not count as naming AC-10.
new_project red-prefix
printf '\n### AC-10\nThe system SHALL keep the cart.\n' >> specs/cart/spec.md
run red specs/cart/spec.md AC-10 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: AC-1 does not name AC-10" 2 "$code"

# A test file that does not exist is an error.
new_project red-missing-file
run red specs/cart/spec.md AC-1 tests/none.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code for a missing test file" 2 "$code"

# The command is one argument after --.
new_project red-usage
run red specs/cart/spec.md AC-1 tests/ac1.test.sh
assert_eq "red: exit code without a command" 2 "$code"
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- sh tests/ac1.test.sh
assert_eq "red: exit code for a command in several arguments" 2 "$code"
run red specs/cart/spec.md AC-1 -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code without a test file" 2 "$code"
run red specs/none.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red: exit code for a missing spec file" 2 "$code"

# A BC is recorded in the same way as an AC.
new_project red-bc
printf '# BC-1 total is the sum\n[ -f impl-bc1 ]\n' > tests/bc1.test.sh
run red specs/cart/spec.md BC-1 tests/bc1.test.sh -- 'sh tests/bc1.test.sh'
assert_eq "red: exit code for a BC" 0 "$code"

# The same spec file gives the same record file for ./ and absolute paths.
new_project red-paths
run red ./specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
run red "$proj/specs/cart/spec.md" AC-2 tests/ac2.test.sh -- 'sh tests/ac2.test.sh'
content="$(cat "$records" 2>/dev/null)"
assert_contains "paths: first record" "$content" "$(printf 'record\tred\tAC-1\t')"
assert_contains "paths: second record" "$content" "$(printf 'record\tred\tAC-2\t')"

# A second red record for the same ID is kept and announced.
new_project red-twice
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "red twice: exit code" 0 "$code"
assert_contains "red twice: message" "$out" "number 2"
assert_eq "red twice: two records" 2 "$(grep -c "$(printf '^record\tred\tAC-1\t')" "$records")"

# change needs an earlier red record, and records the result whatever it is.
new_project change
run change specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "change: exit code without a red record" 2 "$code"
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
touch impl-ac1
printf '# AC-1 shows the total with tax\n[ -f impl-ac1 ]\n' > tests/ac1.test.sh
run change specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "change: exit code after a red record" 0 "$code"
assert_contains "change: record line" "$(cat "$records")" "$(printf 'record\tchange\tAC-1\t')"

# guard records tests that pass before a behavior-preserving change.
new_project guard
guards="$proj/.atdd-kit/run/guard__tidy-cart.records"
run guard tidy-cart tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "guard: exit code for a failing test" 1 "$code"
assert_no_file "guard: no record for a failing test" "$guards"
touch impl-ac1
run guard tidy-cart tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "guard: exit code for a passing test" 0 "$code"
assert_contains "guard: record line" "$(cat "$guards" 2>/dev/null)" "$(printf 'record\tguard\t-\t')"
run guard 'bad name' tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
assert_eq "guard: exit code for a bad name" 2 "$code"

# reset removes the records of one spec file or one guard name.
new_project reset
run red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
run reset specs/cart/spec.md
assert_eq "reset: exit code" 0 "$code"
assert_no_file "reset: the records are gone" "$records"
run reset specs/cart/spec.md
assert_eq "reset: exit code when there is nothing to remove" 0 "$code"

# The run directory can be moved with ATDD_KIT_RUN_DIR.
new_project run-dir
ATDD_KIT_RUN_DIR="$proj/elsewhere" bash "$record" red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh' >/dev/null 2>&1
assert_file "run dir: record file" "$proj/elsewhere/specs__cart__spec.md.records"

# An unknown subcommand is a usage error.
new_project usage
run frobnicate
assert_eq "usage: exit code for an unknown subcommand" 2 "$code"

finish
