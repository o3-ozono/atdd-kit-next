#!/usr/bin/env bash
# BC-2 of specs/completion-check/spec.md, checked with examples: an AC or a BC
# that was recorded as held is shown as held while its test passes, in any order
# with the red records of the task. A new AC and an AC without a held record are
# never held, and record.sh held never records an AC without a run that
# record.sh broken recorded with the same command and the same test files.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# Postcondition: held before or after the red record of another AC.
for order in held-first red-first; do
  new_reworded "$order"
  add_ac 3
  add_test 3 tests/three.test.sh
  if [ "$order" = held-first ]; then
    held 1 tests/one.test.sh
    red 3 tests/three.test.sh
  else
    red 3 tests/three.test.sh
    held 1 tests/one.test.sh
  fi
  touch impl-3
  run_check "$spec" --all 'sh all.sh'
  assert_eq "$order: state of the held AC" "held" "$(state_of AC-1)"
  assert_eq "$order: state of the red AC" "verified" "$(state_of AC-3)"
  assert_eq "$order: state of the AC with the same text" "earlier" "$(state_of AC-2)"
  assert_eq "$order: exit code" 0 "$code"
done

# Postcondition: a BC is recorded in the same way.
new_cart bc
add_ac 1
add_test 1 tests/one.test.sh
touch impl-1
printf '\n## Behavior contracts\n\n### BC-1 add an item\n- Postcondition: the total is the sum.\n' >> "$spec"
printf '# BC-1 the total is the sum\n[ -f impl-1 ] || exit 1\n' > tests/bc.test.sh
commit_all "first task"
sed 's/the total is the sum\.$/the total is the sum with tax./' "$spec" > spec.new && mv spec.new "$spec"
reset_records
mv impl-1 impl-1.off
bash "$record" broken "$spec" BC-1 tests/bc.test.sh -- 'sh tests/bc.test.sh' >/dev/null 2>&1
assert_eq "bc: exit code of record.sh broken" 0 "$?"
mv impl-1.off impl-1
bash "$record" held "$spec" BC-1 tests/bc.test.sh -- 'sh tests/bc.test.sh' >/dev/null 2>&1
assert_eq "bc: exit code" 0 "$?"
run_check "$spec" --all 'sh all.sh'
assert_eq "bc: state" "held" "$(state_of BC-1)"

# Invariant: a new AC is never held, with or without an attempt to record it.
new_reworded invariant
add_ac 3
add_test 3 tests/three.test.sh
touch impl-3
held 3 tests/three.test.sh
run_check "$spec" --all 'sh all.sh'
assert_eq "invariant: state of the new AC" "FAIL" "$(state_of AC-3)"
# Invariant: an AC without a held record is never held.
assert_eq "invariant: state of the reworded AC without a held record" "FAIL" "$(state_of AC-1)"

# Invariant: record.sh held never records an AC without a run that record.sh
# broken recorded with the same command and the same test files.
new_reworded_unseen unseen
held 1 tests/one.test.sh
assert_eq "unseen: held records of the AC" 0 "$(held_records 1)"
run_check "$spec" --all 'sh all.sh'
assert_eq "unseen: state" "FAIL" "$(state_of AC-1)"
new_reworded changed
printf '# one more line\n' >> tests/one.test.sh
held 1 tests/one.test.sh
assert_eq "changed: held records of the AC" 0 "$(held_records 1)"
run_check "$spec" --all 'sh all.sh'
assert_eq "changed: state" "FAIL" "$(state_of AC-1)"

finish
