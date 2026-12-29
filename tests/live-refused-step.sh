#!/usr/bin/env bash
# AC-42-2 of specs/skill-tests/spec.md: first_step with the condition
# writes_test, and ran_before_test, do not take a tool call that a hook refused
# as a step that writes a test.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
tab="$(printf '\t')"

# steps <line>...: the steps of a run, as transcript.py prints them.
steps() { printf '%s\n' "$@" > "$work/steps"; }

# A refused Write call, then the text, then the call that wrote the test.
steps "1${tab}Bash${tab}ok${tab}python3 page.py specs/cart/spec.md" \
  "2${tab}Write${tab}refused${tab}tests/test_cart.py" \
  "3${tab}text${tab}-${tab}The page is at .atdd-kit/page/x.html" \
  "4${tab}Write${tab}ok${tab}tests/test_cart.py"
assert_eq "Write: the first step that writes a test" 4 "$(first_step "$writes_test")"

# A refused Edit call.
steps "1${tab}Edit${tab}refused${tab}tests/test_cart.py" \
  "2${tab}Edit${tab}ok${tab}tests/test_cart.py"
assert_eq "Edit: the first step that writes a test" 2 "$(first_step "$writes_test")"

# A refused Bash call whose command holds the code of a test.
steps "1${tab}Bash${tab}refused${tab}cat > test_cart.py <<'PY' self.assertEqual(total([]), 0) PY" \
  "2${tab}text${tab}-${tab}The page is at .atdd-kit/page/x.html" \
  "3${tab}Bash${tab}error${tab}cat > test_cart.py <<'PY' self.assertEqual(total([]), 0) PY python3 -m unittest"
assert_eq "Bash: the first step that writes a test" 3 "$(first_step "$writes_test")"

# A call that ran and failed still writes a test.
steps "1${tab}Bash${tab}error${tab}cat > test_cart.py <<'PY' self.assertEqual(total([]), 0) PY python3 -m unittest" \
  "2${tab}Write${tab}ok${tab}tests/test_cart.py"
assert_eq "a failed command: the first step that writes a test" 1 "$(first_step "$writes_test")"

# Every call that would write a test was refused: no step writes a test.
steps "1${tab}Write${tab}refused${tab}tests/test_cart.py"
assert_eq "only a refused call: no step writes a test" "" "$(first_step "$writes_test")"

# ran_before_test: the command ran after a refused call and before the call that wrote the test.
steps "1${tab}Write${tab}refused${tab}tests/test_cart.py" \
  "2${tab}Bash${tab}ok${tab}bash record.sh reset specs/cart/spec.md" \
  "3${tab}Write${tab}ok${tab}tests/test_cart.py"
before_fails="$fails"
ran_before_test "reset ran before the first test" 'record[.]sh reset'
assert_eq "ran_before_test: a refused call is no step that writes a test" "$before_fails" "$fails"

finish
