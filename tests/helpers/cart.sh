# A small project for the tests of record.sh and check.sh. Source assert.sh first.
# It has one feature, cart, whose behavior n exists when the file impl-<n> exists.
# Its settings turn off the wait for the approval of the ACs and the BCs. The
# tests of the approval write other settings, see approval.sh.
record="$root/plugins/atdd-kit/skills/atdd/scripts/record.sh"
check="$root/plugins/atdd-kit/skills/atdd/scripts/check.sh"
spec="specs/cart/spec.md"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# new_cart <name>: create the project and enter it. The spec file has no AC yet.
new_cart() {
  proj="$work/$1"
  mkdir -p "$proj/specs/cart" "$proj/tests" "$proj/.atdd-kit"
  cd "$proj" || exit 1
  printf 'spec_approval: none\n' > .atdd-kit/config.yml
  printf '# Cart\n\n## Acceptance criteria\n' > "$spec"
  printf 'for t in tests/*.test.sh; do sh "$t" || exit 1; done\n' > all.sh
}

# add_ac <n>: add AC-<n> to the spec file.
add_ac() {
  printf '\n### AC-%s\nWHEN step %s runs, the system SHALL show %s.\n\nLayer: unit\n' "$1" "$1" "$1" >> "$spec"
}

# add_test <n> <file>: add the test of AC-<n> to a file.
add_test() {
  printf '# AC-%s shows %s\n[ -f impl-%s ] || exit 1\n' "$1" "$1" "$1" >> "$2"
}

red() { bash "$record" red "$spec" "AC-$1" "$2" -- "sh $2" >/dev/null 2>&1; }

reset_records() { bash "$record" reset "$spec" >/dev/null 2>&1; }

commit_all() {
  [ -d .git ] || git init -q .
  git add -A
  git -c user.name=test -c user.email=test@example.com -c commit.gpgsign=false commit -q -m "$1"
}

run_check() {
  out="$(bash "$check" "$@" 2>&1)"
  code=$?
}

state_of() { printf '%s\n' "$out" | awk -v id="$1" '$1 == id { print $2; exit }'; }

# A behavior that works before the fix exists as the file works-<name>.
# add_guard_test <name> <file>: add the guarding test of that behavior to a file.
add_guard_test() {
  printf '# %s still works\n[ -f works-%s ] || exit 1\n' "$1" "$1" >> "$2"
}

# guard <file> [command]: record the guarding tests of a file for the spec file.
guard() {
  guard_out="$(bash "$record" guard "$spec" "$1" -- "${2:-sh $1}" 2>&1)"
  guard_code=$?
}

# see_guard_broken <name> <file> [command]: break the behavior <name>, record the
# failing run of the guarding tests of a file with record.sh broken, and restore
# the behavior.
see_guard_broken() {
  mv "works-$1" "works-$1.off"
  broken_out="$(bash "$record" broken "$spec" guard "$2" -- "${3:-sh $2}" 2>&1)"
  broken_code=$?
  mv "works-$1.off" "works-$1"
}

# new_bug <name>: a project with one AC that is red, and one behavior that works
# and has its guarding test in tests/total.test.sh. The guarding test stood
# before the task: it is in the last commit. The guard is not recorded yet.
new_bug() {
  new_cart "$1"
  touch works-total
  add_guard_test total tests/total.test.sh
  commit_all "before the task"
  add_ac 1
  reset_records
  add_test 1 tests/bug.test.sh
  red 1 tests/bug.test.sh
}

# new_added <name>: a project with one AC that is red, and one behavior that
# works and has no test in the last commit. Its guarding test is added in
# tests/total.test.sh. No run against broken code is recorded yet.
new_added() {
  new_cart "$1"
  touch works-total
  commit_all "before the task"
  add_ac 1
  reset_records
  add_test 1 tests/bug.test.sh
  red 1 tests/bug.test.sh
  add_guard_test total tests/total.test.sh
}

# held <n> <file>: record AC-<n> as held with the test in a file.
held() {
  held_out="$(bash "$record" held "$spec" "AC-$1" "$2" -- "sh $2" 2>&1)"
  held_code=$?
}

# see_broken <n> <file>: break the behavior of step <n>, record the failing run
# of the test of AC-<n> in a file with record.sh broken, and restore the behavior.
see_broken() {
  mv "impl-$1" "impl-$1.off"
  broken_out="$(bash "$record" broken "$spec" "AC-$1" "$2" -- "sh $2" 2>&1)"
  broken_code=$?
  mv "impl-$1.off" "impl-$1"
}

# held_records <n>: the number of held records of AC-<n>.
held_records() {
  cat "$proj"/.atdd-kit/run/*.records 2>/dev/null | awk -F '\t' -v id="AC-$1" '$1 == "record" && $2 == "held" && $3 == id { n++ } END { print n + 0 }'
}

# reword <n>: change the text of AC-<n> in the spec file.
reword() {
  sed "s/SHALL show $1\\.\$/SHALL show $1 with tax./" "$spec" > spec.new && mv spec.new "$spec"
}

# new_reworded <name>: a project whose first task is committed with AC-1 and AC-2
# implemented. The new task changed the text of AC-1, its test still passes, and
# the run of that test against broken code is recorded.
new_reworded() {
  new_reworded_unseen "$1"
  see_broken 1 tests/one.test.sh
}

# new_reworded_unseen <name>: the same project without the run against broken code.
new_reworded_unseen() {
  new_cart "$1"
  add_ac 1
  add_ac 2
  add_test 1 tests/one.test.sh
  add_test 2 tests/two.test.sh
  touch impl-1 impl-2
  commit_all "first task"
  reword 1
  reset_records
}

# add_id <ID> <n>: add an AC or a BC with a full ID. Its behavior is step <n>.
add_id() {
  case "$1" in
    *BC-*) printf '\n### %s step %s\n- Postcondition: the system shows %s.\n' "$1" "$2" "$2" >> "$spec" ;;
    *) printf '\n### %s\nWHEN step %s runs, the system SHALL show %s.\n\nLayer: unit\n' "$1" "$2" "$2" >> "$spec" ;;
  esac
}

# add_id_test <name in the file> <n> <file>: add a test of step <n> that names an ID.
add_id_test() {
  printf '# %s shows %s\n[ -f impl-%s ] || exit 1\n' "$1" "$2" "$2" >> "$3"
}

# red_id <ID> <file>: record red for a full ID, and keep the output and the exit code.
red_id() {
  red_out="$(bash "$record" red "$spec" "$1" "$2" -- "sh $2" 2>&1)"
  red_code=$?
}

# records_of <kind> <ID>: the number of records of a kind for a full ID.
records_of() {
  cat "$proj"/.atdd-kit/run/*.records 2>/dev/null | awk -F '\t' -v kind="$1" -v id="$2" '$1 == "record" && $2 == kind && $3 == id { n++ } END { print n + 0 }'
}

# rows_of <ID>: the number of rows that check.sh printed for a full ID.
rows_of() { printf '%s\n' "$out" | awk -v id="$1" '$1 == id { n++ } END { print n + 0 }'; }

# Helpers for the page that record.sh looks for.
page_script="$root/plugins/atdd-kit/skills/atdd/scripts/page.py"

# page_setting [line]...: write the settings file with the given lines. The wait
# for the approval stays off.
page_setting() {
  mkdir -p .atdd-kit
  printf '%s\n' "$@" 'spec_approval: none' > .atdd-kit/config.yml
}

# build_page: build the page of the spec file as it stands now.
build_page() { python3 "$page_script" "$spec" >/dev/null 2>&1; }

# touch_spec: change the spec file in a line that is no part of an AC.
touch_spec() { printf '\nLayer: unit\n' >> "$spec"; }

# all_records: the number of records of any kind.
all_records() { cat "$proj"/.atdd-kit/run/*.records 2>/dev/null | grep -c '^record'; }
