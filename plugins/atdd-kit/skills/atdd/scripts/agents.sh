#!/usr/bin/env bash
# Read and write who does the work of a scene of the atdd skill: the four keys
# agent_research, agent_ac_reading, agent_implementation, and agent_skills in
# .atdd-kit/config.yml. A key without a line has a default.
#
#   agents.sh show
#       Print the value of each key, one in each line. Exit 1 when a key holds a
#       value that is not valid, name each such key, and print no value then.
#   agents.sh set <key> <value>
#       Write one key to the settings file. Leave every other line as it is.
#   agents.sh launch
#       The command of the hook before a call of the tool that starts a
#       subagent. The event stands on standard input, as Claude Code passes it.
#       A call whose description starts with "atdd-kit " is for a scene. Refuse
#       it when it does not agree with the settings. Always exit with 0, and
#       print something only to refuse a call: a hook that fails must not stop a
#       session.
#
# Exit 2 on a call that is not valid. Run show and set from the root folder of
# the project.
#
#   ATDD_KIT_PYTHON  the command of Python 3 (default: python3)
set -u
script="agents.sh"
. "$(dirname "$0")/settings.sh"

keys="agent_research agent_ac_reading agent_implementation agent_skills"
models="haiku, sonnet, opus, or fable"

usage() {
  cat >&2 <<'USAGE'
agents.sh: usage:
  agents.sh show
  agents.sh set <key> <value>
USAGE
  exit 2
}

# default_of <key>: the value of a key without a line in the settings file.
default_of() {
  case "$1" in agent_ac_reading) echo haiku ;; *) echo none ;; esac
}

# hint <key>: the values that are valid for a key, for a message.
hint() {
  case "$1" in
    agent_skills) echo "use none, or entries <skill> <model value> with commas between them, where a model value is session, $models" ;;
    *) echo "use none, session, $models" ;;
  esac
}

is_model_value() {
  case "$1" in session | haiku | sonnet | opus | fable) return 0 ;; *) return 1 ;; esac
}

# saved_form <key> <value>: print the saved form of a value. Fail when the value
# is not valid for the key.
saved_form() {
  local value rest entry name model names=" " out=""
  value="$(trim "$2")"
  if [ "$value" = none ]; then
    printf 'none'
    return 0
  fi
  if [ "$1" != agent_skills ]; then
    is_model_value "$value" || return 1
    printf '%s' "$value"
    return 0
  fi
  rest="$value,"
  while [ -n "$rest" ]; do
    entry="$(trim "${rest%%,*}")"
    rest="${rest#*,}"
    name="${entry%%[[:space:]]*}"
    model="$(trim "${entry#"$name"}")"
    is_name "$name" && is_model_value "$model" || return 1
    case "$names" in *" $name "*) return 1 ;; esac
    names="$names$name "
    out="${out:+$out, }$name $model"
  done
  printf '%s' "$out"
}

# effective <key>: print the value that counts for a key. When the settings file
# holds a value that is not valid, print the reason instead, and fail.
effective() {
  local count value
  count="$(values_of "$1" | wc -l | tr -d ' ')"
  if [ "$count" -eq 0 ]; then
    default_of "$1"
    return 0
  fi
  if [ "$count" -gt 1 ]; then
    printf 'not valid: %s: the settings file holds %s lines of this key\n' "$1" "$count"
    return 1
  fi
  value="$(values_of "$1")"
  saved_form "$1" "$value" && return 0
  printf "not valid: %s: '%s' (%s)\n" "$1" "$value" "$(hint "$1")"
  return 1
}

cmd_show() {
  local key value bad=0 out=""
  [ "$#" -eq 0 ] || usage
  for key in $keys; do
    if value="$(effective "$key")"; then
      out="$out$key: $value
"
    else
      echo "agents.sh: $value" >&2
      bad=1
    fi
  done
  [ "$bad" -eq 0 ] || exit 1
  printf '%s' "$out"
}

cmd_set() {
  local form
  [ "$#" -eq 2 ] || usage
  case " $keys " in
    *" $1 "*) ;;
    *) die "not a key for subagents: '$1' (use agent_research, agent_ac_reading, agent_implementation, or agent_skills)" ;;
  esac
  form="$(saved_form "$1" "$2")" || die "not valid: $1: '$2' ($(hint "$1"))"
  save_key "$1" "$form" below-comment
}

# read_call: print the description, the model, the type, and the working folder
# of the call in the event, one in each line. A part that the call does not give
# is an empty line.
read_call() {
  "$py" -c '
import json, sys
event = json.load(sys.stdin)
given = event["tool_input"]
for part in (given.get("description"), given.get("model"), given.get("subagent_type"), event.get("cwd")):
    print(part.replace("\n", "\\n") if isinstance(part, str) else "")
' 2>/dev/null
}

# go_to_settings <folder>: go to the folder whose settings count for a call: the
# working folder of the call or the nearest folder above it that holds a settings
# file, but none above the root of the repository. Without one, the root folder of
# the project.
go_to_settings() {
  local folder="$1"
  while [ -n "$folder" ]; do
    if [ -f "$folder/$settings" ]; then
      cd "$folder" 2>/dev/null
      return
    fi
    [ -e "$folder/.git" ] && break
    folder="${folder%/*}"
  done
  cd "${CLAUDE_PROJECT_DIR:-$1}" 2>/dev/null
}

# refuse <reason>: print the answer that makes Claude Code refuse the call.
refuse() {
  "$py" -c '
import json, sys
print(json.dumps({"hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "permissionDecision": "deny",
    "permissionDecisionReason": sys.argv[1],
}}))
' "$1" 2>/dev/null
}

cmd_launch() {
  local input call description model type folder scene key value name rest entry
  py="${ATDD_KIT_PYTHON:-python3}"
  input="$(cat)"
  case "$input" in *'atdd-kit '*) ;; *) return ;; esac
  command -v "$py" >/dev/null 2>&1 || return
  call="$(printf '%s' "$input" | read_call; echo .)"
  { IFS= read -r description; IFS= read -r model; IFS= read -r type; IFS= read -r folder; } <<CALL
$call
CALL
  case "$description" in 'atdd-kit '*) ;; *) return ;; esac

  scene="${description#atdd-kit }"
  name=""
  case "$scene" in
    research) key=agent_research ;;
    ac-reading) key=agent_ac_reading ;;
    implementation) key=agent_implementation ;;
    'skill '*)
      key=agent_skills
      name="${scene#skill }"
      is_name "$name" || key=""
      ;;
    *) key="" ;;
  esac
  if [ -z "$key" ]; then
    refuse "A description that starts with \`atdd-kit \` names a scene of the atdd skill, and this one names none. Make the call again with one of these descriptions, exactly in this form:
atdd-kit research
atdd-kit ac-reading
atdd-kit implementation
atdd-kit skill <name>
For a subagent with another purpose, use a description that does not start with \`atdd-kit \`."
    return
  fi

  go_to_settings "$folder"
  if ! value="$(effective "$key")"; then
    refuse "$value. This key in $settings decides who does the work of \`$scene\`, so no subagent can start for it. Ask the user which value the key gets, and save the answer with \`agents.sh set\`."
    return
  fi
  if [ "$key" = agent_skills ]; then
    # The value of one skill: the model value of its entry, or none.
    rest="$value, "
    value=none
    while [ -n "$rest" ]; do
      entry="${rest%%, *}"
      rest="${rest#*, }"
      [ "${entry% *}" = "$name" ] && value="${entry##* }"
    done
  fi

  case "$type" in
    '' | general-purpose)
      if [ "$value" = session ]; then
        [ -z "$model" ] && return
      elif [ "$value" != none ]; then
        [ "$model" = "$value" ] && return
      fi
      ;;
  esac
  case "$value" in
    none)
      rest="Start no subagent for it."
      case "$scene" in
        ac-reading) rest="$rest Leave the reading out, and say in the report that nobody read the ACs without context." ;;
        *) rest="$rest Do its work in the main conversation." ;;
      esac
      ;;
    session) rest="Make the call again without \`model\`, and without \`subagent_type\` or with the type \`general-purpose\`." ;;
    *) rest="Make the call again with the model \`$value\`, and without \`subagent_type\` or with the type \`general-purpose\`." ;;
  esac
  refuse "This call does not agree with the settings of the project. The key $key in $settings gives \`$scene\` the value $value. $rest Do not change the settings to make the call run."
}

[ "$#" -ge 1 ] || usage
command="$1"
shift
case "$command" in
  show) cmd_show "$@" ;;
  set) cmd_set "$@" ;;
  launch)
    cmd_launch
    exit 0
    ;;
  *) usage ;;
esac
