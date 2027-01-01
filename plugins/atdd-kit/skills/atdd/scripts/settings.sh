# Read and write one key of the settings file of a project. flow.sh, agents.sh,
# and examples.sh source this file. The script that sources it sets `script` to
# its own name for the messages.
LC_ALL=C
export LC_ALL

settings=".atdd-kit/config.yml"

die() {
  echo "$script: $*" >&2
  exit 2
}

# trim <text>: the text without the white space around it.
trim() {
  local t="$1"
  t="${t#"${t%%[![:space:]]*}"}"
  t="${t%"${t##*[![:space:]]}"}"
  printf '%s' "$t"
}

# is_name <text>: succeed when the text is a name of a skill, <skill> or
# <plugin>:<skill>. The word none stands for no skill, so it is no name.
is_name() {
  [ "$1" != none ] && [[ "$1" =~ ^[A-Za-z0-9_-]+(:[A-Za-z0-9_-]+)?$ ]]
}

# values_of <key>: the value of each line of a key in the settings file, one in
# each line, without a comment at its end and without quotes around it.
values_of() {
  [ -f "$settings" ] || return 0
  awk -v key="$1" '
    index($0, key ":") == 1 {
      v = substr($0, length(key) + 2)
      sub(/^#.*$/, "", v)
      sub(/[ \t]+#.*$/, "", v)
      gsub(/^[ \t]+|[ \t\r]+$/, "", v)
      if (v ~ /^".*"$/ || v ~ /^\047.*\047$/) v = substr(v, 2, length(v) - 2)
      print v
    }
  ' "$settings"
}

# replace_settings <file>: make the text of that file the text of the settings
# file, and remove that file. Write into the settings file, so that it keeps its
# permissions.
replace_settings() {
  if ! mkdir -p "$(dirname "$settings")"; then
    rm -f "$1"
    die "cannot create the folder of $settings"
  fi
  if ! cat "$1" > "$settings"; then
    rm -f "$1"
    die "cannot write $settings"
  fi
  rm -f "$1"
}

# save_key <key> <value> [below-comment]: write one key. The first line of the
# key becomes the new line, and every other line of the key is left out. Without
# a line of the key, the new line is the last one. With below-comment, it stands
# directly below the comment that examples.sh wrote for the key, if there is one.
save_key() {
  local tmp
  tmp="$(mktemp)" || die "cannot create a temporary file"
  if [ -f "$settings" ]; then
    # The line goes to awk through the environment: awk reads a backslash in the
    # value of -v as the start of an escape sequence, and a command can hold one.
    if ! LINE="$1: $2" awk -v key="$1" -v below="${3:-}" '
      BEGIN { line = ENVIRON["LINE"] }
      NR == FNR { if (index($0, key ":") == 1) held = 1; next }
      index($0, key ":") == 1 { if (!done) { print line; done = 1 }; next }
      { print }
      below != "" && !held && !done && index($0, "#   Example: " key ": ") == 1 { print line; done = 1 }
      END { if (!done) print line }
    ' "$settings" "$settings" > "$tmp"; then
      rm -f "$tmp"
      die "cannot read $settings"
    fi
  else
    printf '%s\n' "$1: $2" > "$tmp"
  fi
  replace_settings "$tmp"
  echo "saved $1: $2"
}
