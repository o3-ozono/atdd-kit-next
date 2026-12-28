#!/usr/bin/env bash
# A regression test for the page that record.sh looks for
# (specs/completion-check/spec.md): while the settings ask for a page and the
# spec file has none, record.sh records a regression test, records a changed
# regression test, and resets the records without looking for a page.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/cart.sh"

# The bug is recorded as red before the settings ask for a page.
new_bug guard
page_setting "spec_language: en" "spec_page: local"
guard tests/total.test.sh
assert_eq "guard: exit code" 0 "$guard_code"
assert_not_contains "guard: no message about the page" "$guard_out" "page"
assert_eq "guard: records" 1 "$(cat .atdd-kit/run/*.records | grep -c "^record	guard	")"

# A changed regression test is recorded after the fix.
touch impl-1
printf '# total still works, also with tax\n' >> tests/total.test.sh
change_out="$(bash "$record" change "$spec" guard-1 tests/total.test.sh -- 'sh tests/total.test.sh' 2>&1)"
assert_eq "change guard: exit code" 0 "$?"
assert_not_contains "change guard: no message about the page" "$change_out" "page"

# A guard with a name, for a change that keeps the behavior, has no spec file.
named_out="$(bash "$record" guard tidy tests/total.test.sh -- 'sh tests/total.test.sh' 2>&1)"
assert_eq "named guard: exit code" 0 "$?"
assert_not_contains "named guard: no message about the page" "$named_out" "page"

reset_out="$(bash "$record" reset "$spec" 2>&1)"
assert_eq "reset: exit code" 0 "$?"
assert_contains "reset: the message" "$reset_out" "Removed the records"
assert_no_file "reset: no page was built" .atdd-kit/page/specs__cart__spec.html

finish
