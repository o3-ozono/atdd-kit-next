#!/usr/bin/env bash
# BC-1 of specs/completion-check/spec.md: recording a guard for a spec file.
# Each example is one task, written as a list of steps. The task runs twice,
# without and with its guards, and the states of the ACs are compared.
#   red:<n>:<file>    add the test of AC-<n> to the file and record it as red
#   skip:<n>:<file>   add the test of AC-<n> to the file without recording it
#   guard:<file>      add a guarding test to the file and record it
#   fix:<n>           implement AC-<n>
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# run_task <project> <with guards: 1 or 0> <step>...
run_task() {
  local with="$2" step kind rest n file
  new_cart "$1"
  shift 2
  for step in "$@"; do
    case "$step" in red:* | skip:*) n="${step#*:}"; add_ac "${n%%:*}" ;; esac
  done
  reset_records
  touch works-a
  for step in "$@"; do
    kind="${step%%:*}"
    rest="${step#*:}"
    n="${rest%%:*}"
    file="tests/${rest##*:}.test.sh"
    case "$kind" in
      red) add_test "$n" "$file"; red "$n" "$file" ;;
      skip) add_test "$n" "$file" ;;
      fix) touch "impl-$n" ;;
      guard)
        [ "$with" -eq 1 ] || continue
        add_guard_test a "$file"
        see_guard_broken a "$file" "grep works $file | sh"
        guard "$file" "grep works $file | sh"
        assert_eq "$name: exit code of the guard record" 0 "$guard_code"
        ;;
    esac
  done
  run_check "$spec" --no-all
}

# example <name> <step>...
example() {
  name="$1"
  shift
  run_task "$name-plain" 0 "$@"
  plain="$out"
  run_task "$name-guarded" 1 "$@"
  assert_eq "$name: number of guards" \
    "$(printf '%s\n' "$@" | grep -c '^guard:')" "$(printf '%s\n' "$out" | grep -c '^guard-[0-9]')"
  for step in "$@"; do
    n="${step#*:}"
    n="${n%%:*}"
    case "$step" in
      red:*)
        assert_eq "$name: AC-$n without the guards" "verified" "$(printf '%s\n' "$plain" | awk -v id="AC-$n" '$1 == id { print $2; exit }')"
        assert_eq "$name: AC-$n with the guards" "verified" "$(state_of "AC-$n")"
        ;;
      skip:*) assert_eq "$name: AC-$n has no red record" "FAIL" "$(state_of "AC-$n")" ;;
    esac
  done
}

example separate-files     red:1:bug guard:total fix:1
example guard-before-red   guard:total red:1:bug fix:1
example shared-file        red:1:cart guard:cart fix:1
example guard-between-acs  red:1:cart guard:cart red:2:cart fix:1 fix:2
example two-guards         red:1:cart guard:cart guard:cart fix:1
example guard-after-one-fix red:1:cart red:2:cart fix:1 guard:cart fix:2
example skipped-red        red:1:bug skip:2:cart guard:cart fix:1 fix:2

finish
