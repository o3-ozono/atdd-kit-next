#!/usr/bin/env bash
# BC-6-1 of specs/completion-check/spec.md, checked with examples: record.sh
# writes no record of an AC or a BC while the settings ask for a page, Python 3
# is found, and the page is missing or older than the spec file. In every other
# case it records under its usual conditions.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# prepare <kind>: a project in which a record of this kind is taken by the usual
# conditions. Sets the arguments of the record in id and file.
prepare() {
  case "$1" in
    red)
      new_cart "c$n"
      add_ac 1
      reset_records
      add_test 1 tests/one.test.sh
      ;;
    held)
      new_reworded "c$n"
      ;;
    change)
      new_cart "c$n"
      add_ac 1
      reset_records
      add_test 1 tests/one.test.sh
      red 1 tests/one.test.sh
      touch impl-1
      printf '# one more line\n' >> tests/one.test.sh
      ;;
  esac
}

n=0
for kind in red held change; do
  for setting in local artifact none unset; do
    for state in missing stale current; do
      for python in found missing; do
        n=$((n + 1))
        prepare "$kind"
        before="$(all_records)"
        case "$setting" in
          unset) page_setting "spec_language: en" ;;
          *) page_setting "spec_language: en" "spec_page: $setting" ;;
        esac
        case "$state" in
          stale) build_page; touch_spec ;;
          current) build_page ;;
        esac
        [ "$python" = found ] || export ATDD_KIT_PYTHON=no-such-python-command
        bash "$record" "$kind" "$spec" AC-1 tests/one.test.sh -- 'sh tests/one.test.sh' >/dev/null 2>&1
        code=$?
        unset ATDD_KIT_PYTHON
        after="$(all_records)"
        case "$setting-$python-$state" in
          local-found-missing | local-found-stale | artifact-found-missing | artifact-found-stale)
            [ "$code" -ne 0 ] && pass || fail "$kind $setting $state python-$python: record.sh did not refuse"
            assert_eq "$kind $setting $state python-$python: records" "$before" "$after"
            ;;
          *)
            assert_eq "$kind $setting $state python-$python: exit code" 0 "$code"
            assert_eq "$kind $setting $state python-$python: records" "$((before + 1))" "$after"
            ;;
        esac
        cd "$work" && rm -rf "$proj"
      done
    done
  done
done

finish
