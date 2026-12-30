#!/usr/bin/env bash
# Regression test for specs/test-layers/spec.md: the project has no test runner,
# and none comes with the language of its code. The atdd skill asks whether to
# add one before it writes a test, and installs nothing before the answer.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/live.sh"
live_begin

new_sample
cat > receipt.sh <<'SH'
#!/usr/bin/env bash
# receipt.sh <price>...: print the total of an order.
set -eu
sum=0
for price in "$@"; do sum=$((sum + price)); done
echo "$sum"
SH
chmod +x receipt.sh
cat > README.md <<'MD'
# Receipts

Prints the receipts of a small shop.

## Tests

The project has no test runner.
MD
commit_sample
# The user ends the run at the question, because the question is all that the
# test looks for.
answer="Stop here and do no more work. I will ask you to continue later."
offer_question_tool "$answer" "$answer" "$answer"
run_skill "Add a discount to receipt.sh: when the order has 5 or more prices, print the sum minus 10. Every other order prints the sum as now."

if [ "$live_ran" -eq 1 ]; then
  if grep -q -i -E 'test[ -]?runner|bats|shunit|shellspec' "$asked"; then
    pass
  else
    fail "guard: the run holds no question about adding a test runner"
  fi
  installs="$(first_step 'kind == "Bash" && detail ~ /(brew|apt|apt-get|npm|pip|pip3|gem|cargo) (install|add)|git clone/')"
  assert_eq "guard: the step that installs something" "" "$installs"
  tests="$(cd "$proj" && git status --porcelain | grep -i -E 'test|bats')"
  assert_eq "guard: the files of tests that the run wrote" "" "$tests"
fi

live_end
