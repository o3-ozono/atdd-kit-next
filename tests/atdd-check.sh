#!/usr/bin/env bash
# Test check.sh of the atdd skill: it decides the completion conditions from the
# spec file, the records, and the current test results.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
record="$root/plugins/atdd-kit/skills/atdd/scripts/record.sh"
check="$root/plugins/atdd-kit/skills/atdd/scripts/check.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Create a project with a spec file that holds AC-1 and AC-2.
# A test passes when the file impl-<id> exists. all.sh runs both tests.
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
SPEC
  printf '# AC-1 shows the total\n[ -f impl-ac1 ]\n' > tests/ac1.test.sh
  printf '# AC-2 rejects the addition\n[ -f impl-ac2 ]\n' > tests/ac2.test.sh
  printf 'sh tests/ac1.test.sh && sh tests/ac2.test.sh\n' > tests/all.sh
}

rec() { bash "$record" "$@" >/dev/null 2>&1; }

red_both() {
  rec red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
  rec red specs/cart/spec.md AC-2 tests/ac2.test.sh -- 'sh tests/ac2.test.sh'
}

run() {
  out="$(bash "$check" "$@" 2>&1)"
  code=$?
}

line_of() { printf '%s\n' "$out" | grep "^$1 " | head -n 1; }

# Every AC was red, passes now, and its test file is unchanged.
new_project complete
red_both
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "complete: exit code" 0 "$code"
assert_contains "complete: AC-1" "$(line_of AC-1)" "verified"
assert_contains "complete: AC-2" "$(line_of AC-2)" "verified"
assert_contains "complete: result" "$out" "Result: complete"

# An AC with no record and no reason is not complete.
new_project no-record
rec red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "no record: exit code" 1 "$code"
assert_contains "no record: AC-2" "$(line_of AC-2)" "FAIL"
assert_contains "no record: result" "$out" "Result: not complete"

# An AC with a reason and steps counts, and is shown as not verified.
new_project reason
rec red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
cat >> specs/cart/spec.md <<'SPEC'

Not verified: The message is judged by reading it.
Steps: Add 11 units of an item with 10 in stock and read the message.
SPEC
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "reason: exit code" 0 "$code"
assert_contains "reason: AC-2" "$(line_of AC-2)" "not-verified"
assert_contains "reason: the reason is shown" "$out" "The message is judged by reading it."
assert_not_contains "reason: AC-2 is not shown as verified by a test" "$(line_of AC-2)" " verified"

# A reason without steps does not count for an AC.
new_project reason-no-steps
rec red specs/cart/spec.md AC-1 tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
printf '\nNot verified: The message is judged by reading it.\n' >> specs/cart/spec.md
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "reason without steps: exit code" 1 "$code"
assert_contains "reason without steps: AC-2" "$(line_of AC-2)" "FAIL"

# A recorded test that fails now is not complete.
new_project still-red
red_both
touch impl-ac1
run specs/cart/spec.md --all 'sh tests/ac1.test.sh'
assert_eq "still red: exit code" 1 "$code"
assert_contains "still red: AC-2" "$(line_of AC-2)" "FAIL"
assert_contains "still red: AC-1" "$(line_of AC-1)" "verified"

# A test file that changed after red is not complete.
new_project rewritten
red_both
touch impl-ac1 impl-ac2
printf '# AC-2 rejects the addition\ntrue\n' > tests/ac2.test.sh
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "rewritten: exit code" 1 "$code"
assert_contains "rewritten: AC-2" "$(line_of AC-2)" "FAIL"
assert_contains "rewritten: the file is named" "$out" "tests/ac2.test.sh"

# A test file that was deleted after red is not complete.
new_project deleted
red_both
touch impl-ac1 impl-ac2
rm tests/ac2.test.sh
run specs/cart/spec.md --all 'sh tests/ac1.test.sh'
assert_eq "deleted: exit code" 1 "$code"

# A recorded change makes the check pass again, and the output says so.
new_project changed
red_both
touch impl-ac1 impl-ac2
printf '# AC-2 rejects the addition and says why\n[ -f impl-ac2 ]\n' > tests/ac2.test.sh
rec change specs/cart/spec.md AC-2 tests/ac2.test.sh -- 'sh tests/ac2.test.sh'
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "changed: exit code" 0 "$code"
assert_contains "changed: AC-2 is flagged" "$(line_of AC-2)" "changed after red"
assert_not_contains "changed: AC-1 is not flagged" "$(line_of AC-1)" "changed after red"

# Red recorded twice is shown.
new_project red-twice
red_both
rec red specs/cart/spec.md AC-2 tests/ac2.test.sh -- 'sh tests/ac2.test.sh'
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "red twice: exit code" 0 "$code"
assert_contains "red twice: AC-2 is flagged" "$(line_of AC-2)" "red recorded 2 times"

# The command for all tests must pass.
new_project all-fails
red_both
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh && false'
assert_eq "all fails: exit code" 1 "$code"
assert_contains "all fails: line" "$out" "All tests: FAIL"

# --all or --no-all is required.
new_project usage
red_both
run specs/cart/spec.md
assert_eq "usage: exit code without --all" 2 "$code"
touch impl-ac1 impl-ac2
run specs/cart/spec.md --no-all
assert_eq "usage: exit code with --no-all" 0 "$code"
assert_contains "usage: --no-all is shown" "$out" "All tests: not run"
run specs/none.md --no-all
assert_eq "usage: exit code for a missing spec file" 2 "$code"

# A spec file without any AC is not complete.
new_project no-ac
printf '# Cart\n\n## Acceptance criteria\n' > specs/cart/spec.md
run specs/cart/spec.md --no-all
assert_eq "no AC: exit code" 1 "$code"

# An AC without a sentence that holds SHALL is not complete.
new_project no-shall
red_both
printf '\n### AC-3\nThe cart is nice.\n' >> specs/cart/spec.md
printf '# AC-3\n[ -f impl-ac3 ]\n' > tests/ac3.test.sh
rec red specs/cart/spec.md AC-3 tests/ac3.test.sh -- 'sh tests/ac3.test.sh'
touch impl-ac1 impl-ac2 impl-ac3
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "no SHALL: exit code" 1 "$code"
assert_contains "no SHALL: AC-3" "$(line_of AC-3)" "SHALL"
assert_contains "no SHALL: AC-1 is still verified" "$(line_of AC-1)" "verified"

# The same ID twice is not complete.
new_project duplicate
red_both
printf '\n### AC-1\nThe system SHALL keep the cart.\n' >> specs/cart/spec.md
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "duplicate: exit code" 1 "$code"
assert_contains "duplicate: message" "$out" "more than once"

# A heading inside a code block is not an AC.
new_project fence
red_both
printf '\n```text\n### AC-7\n```\n' >> specs/cart/spec.md
touch impl-ac1 impl-ac2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "fence: exit code" 0 "$code"
assert_not_contains "fence: AC-7 is not listed" "$out" "AC-7"

# A BC without a record is listed and does not fail the check.
new_project bc
red_both
printf '\n## Behavior contracts\n\n### BC-1 add an item\n- Postcondition: the total is the sum.\n\n### BC-2 remove an item\n- Postcondition: the item is gone.\n' >> specs/cart/spec.md
printf '# BC-2 the item is gone\n[ -f impl-bc2 ]\n' > tests/bc2.test.sh
rec red specs/cart/spec.md BC-2 tests/bc2.test.sh -- 'sh tests/bc2.test.sh'
touch impl-ac1 impl-ac2 impl-bc2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "bc: exit code" 0 "$code"
assert_contains "bc: BC-1 has no record" "$(line_of BC-1)" "no-record"
assert_contains "bc: BC-2 is verified" "$(line_of BC-2)" "verified"
rm impl-bc2
run specs/cart/spec.md --all 'sh tests/all.sh'
assert_eq "bc: a recorded BC that fails now is not complete" 1 "$code"

# A command that several IDs share runs once.
new_project shared
printf 'echo run >> runs.txt\n[ -f impl-ac1 ] && [ -f impl-ac2 ]\n' > tests/both.sh
printf '# AC-1 AC-2\n' > tests/both.test.sh
rec red specs/cart/spec.md AC-1 tests/both.test.sh -- 'sh tests/both.sh'
rec red specs/cart/spec.md AC-2 tests/both.test.sh -- 'sh tests/both.sh'
touch impl-ac1 impl-ac2
rm -f runs.txt
run specs/cart/spec.md --all 'sh tests/both.sh'
assert_eq "shared: exit code" 0 "$code"
assert_eq "shared: the command ran once" 1 "$(grep -c run runs.txt 2>/dev/null)"

# Guard mode: the guarding tests passed before the change, pass now, and are unchanged.
new_project guard
touch impl-ac1 impl-ac2
rec guard tidy-cart tests/ac1.test.sh tests/ac2.test.sh -- 'sh tests/all.sh'
run --guard tidy-cart --all 'sh tests/all.sh'
assert_eq "guard: exit code" 0 "$code"
assert_contains "guard: result" "$out" "Result: complete"
printf '# AC-2 rejects the addition\ntrue\n' > tests/ac2.test.sh
run --guard tidy-cart --all 'sh tests/all.sh'
assert_eq "guard: exit code after a guarding test changed" 1 "$code"
assert_contains "guard: the file is named" "$out" "tests/ac2.test.sh"

new_project guard-fails
touch impl-ac1 impl-ac2
rec guard tidy-cart tests/ac1.test.sh -- 'sh tests/ac1.test.sh'
rm impl-ac1
run --guard tidy-cart --no-all
assert_eq "guard: exit code when a guarding test fails now" 1 "$code"

new_project guard-none
run --guard tidy-cart --no-all
assert_eq "guard: exit code without any guard record" 1 "$code"

finish
