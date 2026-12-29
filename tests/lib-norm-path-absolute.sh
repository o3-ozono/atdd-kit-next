#!/usr/bin/env bash
# Unit test of norm_path in lib.sh for AC-50-1, AC-50-2, and AC-50-3: an
# absolute path becomes the path relative to the current folder, also when the
# path does not start with $PWD.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/plugins/atdd-kit/skills/atdd/scripts/lib.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/real/project/specs/cart" "$work/real/outside/tests" "$work/real/project/a b"
: > "$work/real/project/specs/cart/spec.md"
ln -s "$work/real" "$work/link"
real="$(cd "$work/real" && pwd -P)"
cd "$work/link/project" || exit 1

assert_eq "through the physical path" "specs/cart/spec.md" "$(norm_path "$real/project/specs/cart/spec.md")"
assert_eq "through the link" "specs/cart/spec.md" "$(norm_path "$work/link/project/specs/cart/spec.md")"
assert_eq "with .. in the path" "specs/cart/spec.md" "$(norm_path "$real/outside/../project/specs/cart/spec.md")"
assert_eq "a file that does not exist in a folder that does" "specs/cart/new.md" "$(norm_path "$real/project/specs/cart/new.md")"
assert_eq "a folder with a space" "a b/test.sh" "$(norm_path "$real/project/a b/test.sh")"
assert_eq "outside, one folder up" "../outside/tests/two.test.sh" "$(norm_path "$real/outside/tests/two.test.sh")"
assert_eq "the current folder" "." "$(norm_path "$real/project")"
cd "$work/link/project/specs/cart" || exit 1
assert_eq "outside, three folders up" "../../../outside/tests/two.test.sh" "$(norm_path "$real/outside/tests/two.test.sh")"
assert_eq "a file of the current folder" "spec.md" "$(norm_path "$real/project/specs/cart/spec.md")"

finish
