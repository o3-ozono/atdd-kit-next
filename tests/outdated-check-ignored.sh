#!/usr/bin/env bash
# AC-119-15 of specs/outdated-tests/spec.md: check.sh prints no failing row for
# a test of an earlier task that only got more lines, for a file with an
# outdated record, for a Markdown file, for a file under the spec folder, and
# for a file that holds no earlier ID of the spec file.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"
. "$root/tests/helpers/approval.sh"
. "$root/tests/helpers/outdated.sh"

# quiet <name>: check.sh names no file for a missing outdated record.
quiet() {
  run_check "$spec" --all 'sh all.sh'
  assert_not_contains "AC-119-15: $1: no row asks for a record" "$out" "record.sh outdated"
  assert_eq "AC-119-15: $1: exit code" 0 "$code"
  assert_eq "AC-119-15: $1: the result" "Result: complete" "$(result)"
}

# shop_with_notes <name> [line of the settings]: a project whose last commit also
# holds files that name AC-1 without being tests, and files without an earlier ID.
shop_with_notes() {
  new_cart "$1"
  [ $# -lt 2 ] || printf '%s\n' "$2" >> .atdd-kit/config.yml
  add_ac 1
  add_ac 2
  add_test 1 tests/one.test.sh
  add_test 2 tests/two.test.sh
  touch impl-1 impl-2
  mkdir -p docs features
  printf 'AC-1 is about step 1.\nIt shows 1.\n' > docs/notes.md
  printf 'AC-1 is about step 1.\nIt shows 1.\n' > specs/cart/notes.txt
  printf 'AC-1 is about step 1.\nIt shows 1.\n' > features/notes.txt
  printf '# Shared by the tests\nset -u\n' > tests/helper.sh
  printf '# AC-10 and AC-1-1 and XAC-1 are other names\ntrue\n' > tests/other.sh
  printf '# AC-5 is not in the spec file yet\ntrue\n' > tests/later.sh
  commit_all "first task"
  reset_records
}

shop_with_notes ignored

add_test 3 tests/one.test.sh
touch impl-3
quiet "a test that only got more lines"

rewrite_one
outdated rewrite tests/one.test.sh 'expects 1, and the task shows 1 with tax'
rm tests/two.test.sh
outdated remove tests/two.test.sh 'checks step 2, which the task drops'
quiet "files with an outdated record"

printf 'AC-1 is about the first step.\n' > docs/notes.md
quiet "a Markdown file"

printf 'AC-1 is about the first step.\n' > specs/cart/notes.txt
quiet "a file under the spec folder"

printf '# Shared by all tests\n' > tests/helper.sh
quiet "a file without an ID"

printf '# AC-10 is another name\n' > tests/other.sh
quiet "a file with other IDs"

# The ID of an AC that the task adds is no earlier ID.
add_ac 5
add_test 5 tests/five.test.sh
red 5 tests/five.test.sh
touch impl-5
printf '# AC-5 is in the spec file now\ntrue\n' > tests/later.sh
quiet "a file with the ID of an AC that the task added"

# The settings name another spec folder.
shop_with_notes folder 'spec_dir: features'
printf 'AC-1 is about the first step.\n' > features/notes.txt
quiet "a file under the spec folder of the settings"
# The folder specs is not the spec folder of this project.
printf 'AC-1 is about the first step.\n' > specs/cart/notes.txt
run_check "$spec" --all 'sh all.sh'
if [ -n "$(unrecorded specs/cart/notes.txt)" ]; then pass; else fail "AC-119-14: a file under specs, which is not the spec folder: no failing row names it"; fi

# A project without a last commit has no test of an earlier task.
new_cart no-commit
add_ac 1
add_test 1 tests/one.test.sh
red 1 tests/one.test.sh
touch impl-1
quiet "no repository"

finish
