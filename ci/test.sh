#!/usr/bin/env bash
# Run every test (*.sh) directly under tests/.
# Exit 1 if any test fails or if no test is found.
set -u
cd "$(dirname "$0")/.."

total=0
failed=()
for t in tests/*.sh; do
  [ -f "$t" ] || continue
  total=$((total + 1))
  echo "=== $t"
  if bash "$t"; then
    echo "--- PASS: $t"
  else
    echo "--- FAIL: $t"
    failed+=("$t")
  fi
done

echo
echo "Ran: ${total}, failed: ${#failed[@]}"
if [ "$total" -eq 0 ]; then
  echo "No tests found" >&2
  exit 1
fi
if [ "${#failed[@]}" -gt 0 ]; then
  printf 'Failed test: %s\n' "${failed[@]}" >&2
  exit 1
fi
