# A folder for temporary files that a test chooses.
#
# The mktemp of macOS does not follow TMPDIR, so a test cannot move the folder
# for temporary files with TMPDIR alone.
#
# use_tmpdir <folder> <bin> <log> [suffix]...: put a command `mktemp` first in
# PATH. Without a path it creates its file or its folder in <folder> and adds
# the path to <log>. With any other argument it runs the mktemp of the system.
#
# For each suffix it also writes the word keep to a file beside the new entry,
# whose name is the name of the entry and the suffix. That file stands for a
# file that was in the folder before the caller of mktemp wrote anything.
#
# While MKTEMP_FAIL is set, the command creates nothing and fails.
use_tmpdir() {
  local dir="$1" bin="$2" log="$3"
  shift 3
  mkdir -p "$dir" "$bin"
  {
    printf '#!/bin/sh\n'
    printf "real='%s'\ndir='%s'\nlog='%s'\nbeside='%s'\n" "$(command -v mktemp)" "$dir" "$log" "$*"
    cat <<'FAKE'
if [ -n "${MKTEMP_FAIL:-}" ]; then
  echo "mktemp: cannot create a file" >&2
  exit 1
fi
case "${1:-}" in
  -d) made="$("$real" -d "$dir/tmp.XXXXXXXXXX")" || exit 1 ;;
  '') made="$("$real" "$dir/tmp.XXXXXXXXXX")" || exit 1 ;;
  *) exec "$real" "$@" ;;
esac
for suffix in $beside; do
  echo keep > "$made$suffix"
done
printf '%s\n' "$made" >> "$log"
printf '%s\n' "$made"
FAKE
  } > "$bin/mktemp"
  chmod +x "$bin/mktemp"
  PATH="$bin:$PATH"
  export PATH
}
