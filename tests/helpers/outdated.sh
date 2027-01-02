# Helpers for the tests of the outdated tests: the existing tests that a task
# rewrites or removes. Source assert.sh and cart.sh first.

# outdated <action> <file> <note>: run record.sh outdated for the spec file.
# Sets outdated_out and outdated_code.
outdated() {
  outdated_out="$(bash "$record" outdated "$spec" "$@" 2>&1)"
  outdated_code=$?
}

# rows: run check.sh without the command for all tests. The rows are in $out.
rows() { run_check "$spec" --no-all; }

# row_of <name>: the row with that name.
row_of() { printf '%s\n' "$out" | awk -v id="$1" '$1 == id { print; exit }'; }

# note_of <name>: the line after the row with that name, without the spaces at
# its start.
note_of() { printf '%s\n' "$out" | awk -v id="$1" 'hit { sub(/^[ \t]+/, ""); print; exit } $1 == id { hit = 1 }'; }

# outdated_rows: the names of the rows of the outdated records, in one line.
outdated_rows() { printf '%s\n' "$out" | awk '$1 ~ /^outdated-[0-9]+$/ { print $1 }' | paste -sd ' ' -; }

# seen: run check.sh and print one line for each outdated record: its name, its
# state, the first word of its detail, which is its file with a colon, and the
# line after its row.
seen() {
  rows
  printf '%s\n' "$out" | awk '
    hit { sub(/^[ \t]+/, ""); print name "|" $0; hit = 0; next }
    $1 ~ /^outdated-[0-9]+$/ { name = $1 "|" $2 "|" $3; hit = 1 }
  '
}

# unrecorded <path>: the rows that fail because the task took a line from the
# file and no outdated record names it.
unrecorded() {
  printf '%s\n' "$out" | awk -v path="$1" '$2 == "FAIL" && index($0, path) && index($0, "record.sh outdated")'
}

# new_shop <name>: a project whose first task is committed: AC-1 and AC-2 with
# their tests in tests/one.test.sh and tests/two.test.sh, both implemented, and
# a test without an ID in tests/total.test.sh. The second task has started:
# record.sh reset has run. The settings turn the wait for the approval off.
new_shop() {
  new_cart "$1"
  add_ac 1
  add_ac 2
  add_test 1 tests/one.test.sh
  add_test 2 tests/two.test.sh
  touch impl-1 impl-2 works-total
  add_guard_test total tests/total.test.sh
  commit_all "first task"
  reset_records
}

# rewrite_one: change a line of the test of AC-1. The test still passes.
rewrite_one() { printf '# AC-1 shows 1 with tax\n[ -f impl-1 ] || exit 1\n' > tests/one.test.sh; }
