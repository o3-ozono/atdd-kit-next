#!/usr/bin/env bash
# Record what the real xcodebuild and xcresulttool give for the package of
# xcode-sample.sh, for the fake commands in tests/fixtures/xcode-test/bin.
# Run it by hand on a Mac with Xcode when a new Xcode changes the output:
#
#   bash tests/helpers/xcode-record.sh
#
# Each case is a folder with four files: the arguments of xcodebuild (args), its
# exit code (exit), its output (output.txt), and the tests of the result bundle
# (tests.json). The path of the package and the data of the Mac are replaced, and
# a line of the output with a link, such as the place to report a bug, is left out.
set -u
root="$(cd "$(dirname "$0")/../.." && pwd)"
. "$root/tests/helpers/xcode-sample.sh"
have_xcode || { echo "This needs Xcode." >&2; exit 1; }
out="$root/tests/fixtures/xcode-test"
work="$(mktemp -d)" || exit 1
work="$(cd "$work" && pwd -P)" || exit 1
trap 'rm -rf "$work"' EXIT
xcode_sample "$work/sample"
cp -R "$work/sample" "$work/broken"
break_sample "$work/broken"

# record <case> <package> <argument of xcodebuild>...
record() {
  local name="$1" package="$2" bundle="$work/$1.xcresult"
  shift 2
  mkdir -p "$out/$name"
  printf '%s\n' "$@" > "$out/$name/args"
  (cd "$work/$package" && xcodebuild "$@" -resultBundlePath "$bundle") > "$work/$name.txt" 2>&1
  echo $? > "$out/$name/exit"
  xcrun xcresulttool get test-results tests --path "$bundle" --compact > "$work/$name.json"
  python3 - "$work" "$work/$name.txt" "$work/$name.json" "$out/$name" <<'PY'
import json
import re
import sys

work, text, tree, out = sys.argv[1:]


def clean(s):
    s = s.replace(work, "/work").replace(work.removeprefix("/private"), "/work")
    return re.sub(r"id:[0-9A-Fa-f-]{16,}", "id:00000000-0000000000000000", s)


with open(text, encoding="utf-8") as f, open(f"{out}/output.txt", "w", encoding="utf-8") as g:
    g.writelines(line for line in clean(f.read()).splitlines(True) if "https://" not in line)
with open(tree, encoding="utf-8") as f:
    data = json.loads(clean(f.read()))
data["devices"] = []
with open(f"{out}/tests.json", "w", encoding="utf-8") as g:
    json.dump(data, g, ensure_ascii=False, indent=1)
    g.write("\n")
PY
}

(cd "$work/sample" && xcodebuild build-for-testing -scheme Sample -destination platform=macOS -derivedDataPath dd -quiet) > "$work/build.txt" 2>&1 &
record broken broken test -scheme Sample -destination platform=macOS -derivedDataPath dd -quiet -only-testing:SampleTests/OldTests/testPlus &
wait
run="test-without-building -scheme Sample -destination platform=macOS -derivedDataPath dd"
record passed sample $run -only-testing:SampleTests/OldTests/testPlus -only-testing:SampleTests/NewSuite &
record failed sample $run -only-testing:SampleTests/OldTests &
record none sample $run -only-testing:SampleTests/NewSuite/sums &
record partly sample $run -only-testing:SampleTests/OldTests/testPlus -only-testing:SampleTests/NoSuchTests -only-testing SampleTests/NewSuite/sums &
wait
record skipped sample $run -only-testing:SampleTests/OldTests/testSkips &
record expected sample $run -only-testing:SampleTests/OldTests/testExpected &
record every sample $run &
wait
for f in "$out"/*/exit; do echo "$(basename "$(dirname "$f")"): $(cat "$f")"; done
