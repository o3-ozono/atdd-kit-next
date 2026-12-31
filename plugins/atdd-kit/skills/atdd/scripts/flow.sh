#!/usr/bin/env bash
# Read and write the flow of a project: the four keys flow_before, flow_after,
# flow_issue, and flow_until in .atdd-kit/config.yml.
#
#   flow.sh show
#       Print the steps of the flow that the settings file holds, one in each
#       line. Exit 1 when a key is missing or holds a value that is not valid,
#       and print no step then.
#   flow.sh steps <flow_before> <flow_after> <flow_issue> <flow_until>
#       Print the steps of these four values. Read and write no file.
#   flow.sh set <key> <value>
#       Write one key to the settings file. Leave every other line as it is.
#
# Exit 2 on a call that is not valid. Run the script from the root folder of
# the project.
set -u
script="flow.sh"
. "$(dirname "$0")/settings.sh"

keys="flow_before flow_after flow_issue flow_until"

usage() {
  cat >&2 <<'USAGE'
flow.sh: usage:
  flow.sh show
  flow.sh steps <flow_before> <flow_after> <flow_issue> <flow_until>
  flow.sh set <key> <value>
USAGE
  exit 2
}

# hint <key>: the values that are valid for a key, for a message.
hint() {
  case "$1" in
    flow_before | flow_after) echo "use none, or names of skills with commas between them" ;;
    flow_issue) echo "use create or none" ;;
    flow_until) echo "use report, commit, pr, merge, or release" ;;
  esac
}

# saved_form <key> <value>: print the saved form of a value. Fail when the value
# is not valid for the key.
saved_form() {
  local key="$1" value rest part out=""
  value="$(trim "$2")"
  case "$key" in
    flow_issue)
      case "$value" in create | none) printf '%s' "$value" ;; *) return 1 ;; esac
      ;;
    flow_until)
      case "$value" in report | commit | pr | merge | release) printf '%s' "$value" ;; *) return 1 ;; esac
      ;;
    flow_before | flow_after)
      if [ "$value" = none ]; then
        printf 'none'
        return 0
      fi
      [ -n "$value" ] || return 1
      rest="$value,"
      while [ -n "$rest" ]; do
        part="$(trim "${rest%%,*}")"
        rest="${rest#*,}"
        is_name "$part" || return 1
        out="${out:+$out, }$part"
      done
      printf '%s' "$out"
      ;;
    *) return 1 ;;
  esac
}

# print_steps <flow_before> <flow_after> <flow_issue> <flow_until>: print the
# steps of four values in their saved form.
print_steps() {
  local n=0 name
  step() {
    n=$((n + 1))
    printf '%s. %s\n' "$n" "$1"
  }
  step interview
  if [ "$3" = create ]; then step issue; fi
  if [ "$1" != none ]; then
    for name in $(printf '%s' "$1" | tr ',' ' '); do step "skill $name"; done
  fi
  step atdd
  if [ "$2" != none ]; then
    for name in $(printf '%s' "$2" | tr ',' ' '); do step "skill $name"; done
  fi
  case "$4" in commit | pr | merge | release) step commit ;; esac
  case "$4" in pr | merge | release) step pr ;; esac
  case "$4" in merge | release) step merge ;; esac
  case "$4" in release) step release ;; esac
}

cmd_show() {
  local key count value form bad=0 before="" after="" issue="" until=""
  [ "$#" -eq 0 ] || usage
  for key in $keys; do
    count="$(values_of "$key" | wc -l | tr -d ' ')"
    if [ "$count" -eq 0 ]; then
      echo "flow.sh: missing: $key" >&2
      bad=1
      continue
    fi
    if [ "$count" -gt 1 ]; then
      echo "flow.sh: not valid: $key: the settings file holds $count lines of this key" >&2
      bad=1
      continue
    fi
    value="$(values_of "$key")"
    if ! form="$(saved_form "$key" "$value")"; then
      echo "flow.sh: not valid: $key: '$value' ($(hint "$key"))" >&2
      bad=1
      continue
    fi
    case "$key" in
      flow_before) before="$form" ;;
      flow_after) after="$form" ;;
      flow_issue) issue="$form" ;;
      flow_until) until="$form" ;;
    esac
  done
  if [ "$bad" -ne 0 ]; then
    echo "flow.sh: the flow is not decided. Decide it with the user, as references/setup.md of the atdd skill says." >&2
    exit 1
  fi
  print_steps "$before" "$after" "$issue" "$until"
}

cmd_steps() {
  local key form before="" after="" issue="" until=""
  [ "$#" -eq 4 ] || usage
  for key in $keys; do
    form="$(saved_form "$key" "$1")" || die "not valid: $key: '$1' ($(hint "$key"))"
    case "$key" in
      flow_before) before="$form" ;;
      flow_after) after="$form" ;;
      flow_issue) issue="$form" ;;
      flow_until) until="$form" ;;
    esac
    shift
  done
  print_steps "$before" "$after" "$issue" "$until"
}

cmd_set() {
  local key form
  [ "$#" -eq 2 ] || usage
  key="$1"
  case " $keys " in
    *" $key "*) ;;
    *) die "not a key of the flow: '$key' (use flow_before, flow_after, flow_issue, or flow_until)" ;;
  esac
  form="$(saved_form "$key" "$2")" || die "not valid: $key: '$2' ($(hint "$key"))"
  save_key "$key" "$form"
}

[ "$#" -ge 1 ] || usage
command="$1"
shift
case "$command" in
  show) cmd_show "$@" ;;
  steps) cmd_steps "$@" ;;
  set) cmd_set "$@" ;;
  *) usage ;;
esac
