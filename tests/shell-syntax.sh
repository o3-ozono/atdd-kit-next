#!/usr/bin/env bash
# Check that every shell script in the repository parses without syntax errors.
set -u
cd "$(dirname "$0")/.."

status=0
count=0
while IFS= read -r f; do
  count=$((count + 1))
  if ! bash -n "$f"; then
    echo "Syntax error: $f" >&2
    status=1
  fi
done < <(git ls-files '*.sh')

echo "Scripts checked: ${count}"
[ "$count" -gt 0 ] || { echo "No scripts found" >&2; status=1; }
exit "$status"
