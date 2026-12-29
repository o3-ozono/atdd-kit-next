#!/usr/bin/env bash
# A regression test for remove_probes (specs/skill-tests/spec.md): when the path
# of the folder for temporary files holds no space, it removes every folder
# that new_probe created, with everything inside it.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"
. "$root/tests/helpers/assert.sh"
. "$root/tests/helpers/probe.sh"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

(
  new_probe
  first="$box"
  new_probe
  second="$box"
  echo inside > "$second/inside"
  printf '%s\n%s\n' "$first" "$second" > "$work/boxes"
  remove_probes
)
first="$(sed -n 1p "$work/boxes")"
second="$(sed -n 2p "$work/boxes")"

if [ -n "$first" ] && [ -n "$second" ] && [ "$first" != "$second" ]; then
  pass
else
  fail "new_probe did not create two folders: '$first' and '$second'"
fi
assert_no_file "the folder of the first probe" "$first"
assert_no_file "the folder of the second probe" "$second"

finish
