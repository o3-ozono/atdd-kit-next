# Shared helpers for the tests. Source this file, then call finish at the end.
checks=0
fails=0

pass() { checks=$((checks + 1)); }

fail() {
  checks=$((checks + 1))
  fails=$((fails + 1))
  echo "FAIL: $*" >&2
}

# assert_eq <name> <expected> <actual>
assert_eq() {
  if [ "$2" = "$3" ]; then pass; else fail "$1: expected '$2', got '$3'"; fi
}

# assert_contains <name> <text> <part>
assert_contains() {
  case "$2" in
    *"$3"*) pass ;;
    *)
      fail "$1: the output does not contain '$3'"
      printf '%s\n' "$2" | sed 's/^/    | /' >&2
      ;;
  esac
}

# assert_not_contains <name> <text> <part>
assert_not_contains() {
  case "$2" in
    *"$3"*)
      fail "$1: the output contains '$3'"
      printf '%s\n' "$2" | sed 's/^/    | /' >&2
      ;;
    *) pass ;;
  esac
}

# assert_file <name> <path>
assert_file() {
  if [ -f "$2" ]; then pass; else fail "$1: no file at '$2'"; fi
}

# assert_no_file <name> <path>
assert_no_file() {
  if [ -e "$2" ]; then fail "$1: '$2' exists"; else pass; fi
}

finish() {
  echo "Checks: ${checks}, failed: ${fails}"
  [ "$checks" -gt 0 ] && [ "$fails" -eq 0 ]
}
