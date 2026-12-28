#!/usr/bin/env bash
# BC-3 of specs/completion-check/spec.md, checked with examples: the scripts take
# the whole ID as one name. IDs that differ in the issue number, in the letters,
# or in the number never share a record or a row.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

ids="AC-1-1 AC-11-1 AC-1-11 BC-1-1 AC-1 BC-1 AC-11"

# Each ID has its own test file and its own step. All are red, and only the
# step of one ID is implemented.
for done_id in $ids; do
  new_cart "only-$done_id"
  n=0
  for id in $ids; do n=$((n + 1)); add_id "$id" "$n"; done
  reset_records
  n=0
  for id in $ids; do
    n=$((n + 1))
    add_id_test "$id" "$n" "tests/t$n.test.sh"
    red_id "$id" "tests/t$n.test.sh"
    assert_eq "$done_id: red for $id" 0 "$red_code"
    assert_eq "$done_id: red records of $id" 1 "$(records_of red "$id")"
    [ "$id" = "$done_id" ] && touch "impl-$n"
  done
  run_check "$spec" --no-all
  for id in $ids; do
    assert_eq "$done_id: rows of $id" 1 "$(rows_of "$id")"
    if [ "$id" = "$done_id" ]; then
      assert_eq "$done_id: state of $id" "verified" "$(state_of "$id")"
    else
      assert_eq "$done_id: state of $id" "FAIL" "$(state_of "$id")"
    fi
  done
done

finish
