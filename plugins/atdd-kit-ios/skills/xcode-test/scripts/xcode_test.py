#!/usr/bin/env python3
"""Run the tests of an Xcode project and judge the result.

Usage: python3 xcode_test.py <arguments of xcodebuild>

xcodebuild exits with 0 when no test matches -only-testing, so its exit code
alone does not say whether the tests ran. This script runs xcodebuild with the
given arguments, reads the tests from the result bundle, and fails when no test
ran, also for a single -only-testing.

Exit codes:
  0  xcodebuild exited with 0, a test ran, no test failed, and a test ran for
     each -only-testing
  1  any other result of a run
  2  xcodebuild was not started, because of the arguments or because it is missing
"""
import collections
import json
import os
import shutil
import subprocess
import sys
import tempfile
import urllib.parse

ACTIONS = ("test", "test-without-building")
ONLY = "-only-testing"
BUNDLE = "-resultBundlePath"

# identifier: the test as -only-testing names it. result: the value in the
# result bundle. message: the first failure message, or an empty text.
Test = collections.namedtuple("Test", "identifier result message")


def selections(arguments):
    """Return the values of -only-testing, and the lines of each list given as @<path>."""
    chosen = []
    for i, argument in enumerate(arguments):
        if argument.startswith(ONLY + ":"):
            values = [argument[len(ONLY) + 1:]]
        elif argument == ONLY:
            values = arguments[i + 1:i + 2]
        else:
            continue
        for value in values:
            if value.startswith("@"):
                with open(value[1:], encoding="utf-8") as f:
                    chosen += [line.strip() for line in f if line.strip()]
            else:
                chosen.append(value)
    return chosen


def belongs(identifier, selection):
    """Tell whether -only-testing with the selection runs the test.

    xcodebuild also takes the name of an XCTest method with parentheses. It
    never takes a function of Swift Testing without them.
    """
    if identifier == selection or identifier.startswith(selection + "/"):
        return True
    return not identifier.endswith(")") and identifier + "()" == selection


def nodes_of(node, kind):
    """Yield the nodes of a kind in the tree of a result bundle, in order."""
    if node.get("nodeType") == kind:
        yield node
    for child in node.get("children", []):
        yield from nodes_of(child, kind)


def read_tests(bundle):
    """Return the tests of a result bundle, or None when it cannot be read."""
    command = ["xcrun", "xcresulttool", "get", "test-results", "tests", "--path", bundle]
    try:
        done = subprocess.run(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=True)
        tests = []
        for case in nodes_of({"children": json.loads(done.stdout)["testNodes"]}, "Test Case"):
            # test://com.apple.xcode/<project>/<target>/<suite>/<test>, with percent-encoding
            path = urllib.parse.urlsplit(case["nodeIdentifierURL"]).path
            identifier = urllib.parse.unquote(path.split("/", 2)[2])
            failure = next(nodes_of(case, "Failure Message"), {})
            tests.append(Test(identifier, case["result"], failure.get("name", "")))
        return tests
    except (OSError, subprocess.CalledProcessError, ValueError, LookupError, TypeError, AttributeError):
        return None


def report(exit_code, tests, chosen):
    """Return the lines that judge a run. The last one is the verdict.

    tests is None when the result bundle cannot be read.
    """
    lines = []
    passed = False
    if tests is not None:
        count = collections.Counter(t.result for t in tests)
        failed = [t for t in tests if t.result not in ("Passed", "Skipped", "Expected Failure")]
        ran = [t for t in tests if t.result != "Skipped"]
        missing = [s for s in chosen if not any(belongs(t.identifier, s) for t in ran)]
        passed = exit_code == 0 and ran and not failed and not missing
        lines.append(f"Tests: {count['Passed']} passed, {len(failed)} failed, "
                     f"{count['Expected Failure']} expected failures, {count['Skipped']} skipped")
        for test in failed:
            message = test.message.strip().split("\n")[0]
            lines.append(f"Failed: {test.identifier}" + (f": {message}" if message else ""))
        if not ran:
            lines.append("No test ran.")
        lines += [f"Not run: {s}" for s in missing]
    elif exit_code == 0:
        lines.append("The result bundle cannot be read.")
    if exit_code:
        lines.append(f"xcodebuild exited with {exit_code}.")
    return [*lines, "Result: passed" if passed else "Result: failed"]


def errors_of(log):
    """Return the different lines of the log that hold an error."""
    with open(log, encoding="utf-8", errors="replace") as f:
        return list(dict.fromkeys(line.rstrip("\n") for line in f if "error:" in line))


def refuse(message):
    print(f"xcode_test.py: {message}", file=sys.stderr)
    return 2


def main(arguments):
    if not any(action in arguments for action in ACTIONS):
        return refuse("no test action. Give test or test-without-building.")
    if BUNDLE in arguments:
        return refuse(f"{BUNDLE} is not allowed. The script gives each run a path of its own.")
    try:
        chosen = selections(arguments)
    except (OSError, ValueError) as e:
        return refuse(f"the list of tests cannot be read: {e}")
    if shutil.which("xcodebuild") is None:
        return refuse("the command xcodebuild was not found. Install Xcode.")

    folder = tempfile.mkdtemp(prefix="xcode-test-")
    bundle = os.path.join(folder, "result.xcresult")
    log = os.path.join(folder, "xcodebuild.log")
    with open(log, "wb") as f:
        exit_code = subprocess.run(["xcodebuild", *arguments, BUNDLE, bundle],
                                   stdout=f, stderr=subprocess.STDOUT).returncode
    tests = read_tests(bundle)
    errors = errors_of(log) if exit_code and not tests else []
    *lines, verdict = report(exit_code, tests, chosen)
    print("\n".join([*errors, *lines, f"Result bundle: {bundle}", f"Log: {log}", verdict]))
    return 0 if verdict == "Result: passed" else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
