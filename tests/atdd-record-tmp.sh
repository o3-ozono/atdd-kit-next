#!/usr/bin/env bash
# AC-48-1 of specs/completion-check/spec.md: record.sh creates no entry directly
# in the folder for temporary files other than the entries that mktemp creates,
# and leaves no entry of its own there when it exits.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/tmpdir.sh"

# Beside each entry that mktemp creates stand two files that are not of
# record.sh: one whose name ends in .red and one whose name ends in .files.
tmp="$work/tmpdir"
use_tmpdir "$tmp" "$work/bin" "$work/made" .red .files

# left: the entries directly in the folder, without the files that stand beside.
left() { ls -A "$tmp" | grep -v -e '\.red$' -e '\.files$'; }

# lost: the files beside the entries of mktemp that are gone or changed.
lost() {
  while IFS= read -r made; do
    for suffix in .red .files; do
      [ "$(cat "$made$suffix" 2>/dev/null)" = keep ] || basename "$made$suffix"
    done
  done < "$work/made"
}

# The test of AC-1 writes down what is directly in the folder for temporary
# files each time record.sh runs it.
ATDD_TMP="$tmp"
ATDD_SEEN="$work/seen"
ATDD_RUNS="$work/runs"
export ATDD_TMP ATDD_SEEN ATDD_RUNS

new_cart project
touch works-total
add_guard_test total tests/total.test.sh
commit_all "before the task"
add_ac 1
reset_records
printf 'echo run >> "$ATDD_RUNS"\nls -A "$ATDD_TMP" >> "$ATDD_SEEN"\n' > tests/bug.test.sh
add_test 1 tests/bug.test.sh

# record.sh red runs the test once.
red 1 tests/bug.test.sh
assert_eq "red: exit code" 0 "$?"
assert_eq "red: records" 1 "$(records_of red AC-1)"
assert_eq "red: entries left in the folder" "" "$(left)"
assert_eq "red: files of others that are gone or changed" "" "$(lost)"

# record.sh guard runs the guarding test, and then the test that was red.
guard tests/total.test.sh
assert_eq "guard: exit code" 0 "$guard_code"
assert_contains "guard: the message" "$guard_out" "Recorded guard-1"
assert_eq "guard: entries left in the folder" "" "$(left)"
assert_eq "guard: files of others that are gone or changed" "" "$(lost)"
assert_eq "runs of the test that was red" 2 "$(grep -c . "$ATDD_RUNS" 2>/dev/null)"

# Each entry that the test saw is one that mktemp created, or a file beside it.
sort -u "$ATDD_SEEN" 2>/dev/null | while IFS= read -r name; do
  grep -Fqx -e "$tmp/$name" -e "$tmp/${name%.red}" -e "$tmp/${name%.files}" "$work/made" || echo "$name"
done > "$work/other"
assert_eq "entries that mktemp did not create" "" "$(cat "$work/other")"
if [ -s "$ATDD_SEEN" ]; then pass; else fail "the test saw no entry of record.sh in the folder"; fi

finish
