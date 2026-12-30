# A project for the tests of flow.sh. Source assert.sh first.
flow="$root/plugins/atdd-kit/skills/setup/scripts/flow.sh"
settings_file=".atdd-kit/config.yml"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# new_project <name>: create an empty project and enter it.
new_project() {
  proj="$work/$1"
  mkdir -p "$proj"
  cd "$proj" || exit 1
}

# settings <line>...: write the settings file with these lines.
settings() {
  mkdir -p .atdd-kit
  printf '%s\n' "$@" > "$settings_file"
}

# run_flow <argument>...: run flow.sh in the project. Keep the standard output
# in out, the standard error in err, and the exit code in code.
run_flow() {
  bash "$flow" "$@" > "$work/stdout" 2> "$work/stderr"
  code=$?
  out="$(cat "$work/stdout")"
  err="$(cat "$work/stderr")"
}

# err_line <text>: succeed when a line of the standard error is this text.
err_line() { grep -Fxq -- "$1" "$work/stderr"; }

# err_start <text>: succeed when a line of the standard error starts with this text.
err_start() {
  awk -v t="$1" 'index($0, t) == 1 { found = 1 } END { exit !found }' "$work/stderr"
}

# state: the paths and the contents of every file of the project.
state() {
  find . -type f | LC_ALL=C sort | while IFS= read -r f; do
    printf '%s\n' "$f"
    cat "$f"
  done
}
