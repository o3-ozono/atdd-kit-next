# Helpers for the tests that run the skill xcode-test with `claude -p` on a
# Swift package. Source assert.sh, live.sh, and xcode-sample.sh first.
# The agent runs the tests with the xcodebuild of Xcode, because it also calls
# xcodebuild to look at the project, and a fake refuses such a call.
plugin="$root/plugins/atdd-kit-ios"

# The verdict of a run also depends on these files and on the plugin of the atdd
# skill, so add them to the key of live.sh.
eval "$(declare -f live_key | sed '1s/^live_key/live_key_base/')"
live_key() {
  {
    live_key_base
    cat "$root/tests/helpers/xcode-skill.sh" "$root/tests/helpers/xcode-sample.sh"
    [ -z "${with_atdd:-}" ] || (plugin="$root/plugins/atdd-kit"; live_key_base)
  } | { sha256sum 2>/dev/null || shasum -a 256; } | cut -d ' ' -f 1
}

# need_xcode: print SKIP and pass without Xcode.
need_xcode() {
  if ! have_xcode; then
    echo "SKIP: $live_name needs Xcode."
    exit 0
  fi
}

# xcode_project: create the sample with the package of xcode-sample.sh and with
# the rules for its tests, and enter it.
xcode_project() {
  new_sample
  xcode_sample "$proj"
  printf 'dd/\n.build/\n' >> .gitignore
  cat > CLAUDE.md <<'MD'
# Sample

A Swift package. Its tests run with `xcodebuild`, not with `swift test`:

- the scheme: `Sample`
- the destination: `platform=macOS`
- the folder for the build: `-derivedDataPath dd`
MD
}

# commands: the commands of the Bash calls of the last run, one in each line.
commands() { awk -F '\t' '$2 == "Bash" && $3 != "refused" { print $4 }' "$work/events"; }

# direct_tests: the commands that start xcodebuild with a test action and do not
# name the script.
direct_tests() {
  commands | grep -E '(^|[^A-Za-z_])xcodebuild[[:space:]]([^|;&]*[[:space:]])?(test|test-without-building)([[:space:]]|$)' \
    | grep -vF 'xcode_test.py'
}
