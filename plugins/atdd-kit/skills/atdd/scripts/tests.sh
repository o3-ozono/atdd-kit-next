#!/usr/bin/env bash
# Show and save the two test commands of a project in .atdd-kit/config.yml:
#   test_command         the command that runs every test of the project
#   test_select_command  the command that runs the tests that the project
#                        selects for a change, or the word none: the completion
#                        check then runs every test
# check.sh runs one of the two when it gets neither --all nor --no-all.
#
# usage: tests.sh show
#        tests.sh all '<command>'
#        tests.sh select '<command>'
#        tests.sh select none
# A command is saved character for character, without the white space around
# it. Run this script from the root folder of the project.
set -u
script="tests.sh"
here="$(cd "$(dirname "$0")" && pwd)"
. "$here/lib.sh"
. "$here/settings.sh"

usage() {
  die "usage: tests.sh show | tests.sh all '<command>' | tests.sh select '<command>' | tests.sh select none"
}

# in_quotes <text>: succeed when the text is in one pair of quotes: it starts
# and ends with the same quote and holds no other one of that kind. The settings
# would give such a text back without its quotes.
in_quotes() {
  local q inner
  [ "${#1}" -ge 2 ] || return 1
  q="${1:0:1}"
  case "$q" in
    '"' | "'") ;;
    *) return 1 ;;
  esac
  [ "${1:$((${#1} - 1))}" = "$q" ] || return 1
  inner="${1:1:$((${#1} - 2))}"
  case "$inner" in
    *"$q"*) return 1 ;;
  esac
  return 0
}

# shown <key>: the line of a key, with the words for a key that is not set.
shown() {
  local v
  v="$(command_setting "$1")"
  printf '%s: %s\n' "$1" "${v:-not set}"
}

case "${1:-}" in
  show)
    [ "$#" -eq 1 ] || usage
    shown test_command
    shown test_select_command
    chosen="$(chosen_command)"
    printf 'completion check: %s\n' "${chosen:-no command}"
    ;;
  all | select)
    [ "$#" -eq 2 ] || usage
    key=test_command
    [ "$1" = all ] || key=test_select_command
    value="$(trim "$2")"
    [ -n "$value" ] || die "the command is empty. Give the command as one quoted argument."
    case "$value" in
      *'
'*) die "the command has more than one line. Give a command of one line." ;;
    esac
    if in_quotes "$value"; then
      die "the command is in quotes, and the settings would give it back without them. Give it without quotes around the whole command."
    fi
    if [ "$1" = all ] && [ "$value" = none ]; then
      die "none is no command for every test. 'tests.sh select none' keeps every test in the completion check."
    fi
    save_key "$key" "$value" below-comment
    ;;
  *) usage ;;
esac
