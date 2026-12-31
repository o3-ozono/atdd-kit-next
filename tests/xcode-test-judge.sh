#!/usr/bin/env bash
# BC-107-1 of specs/xcode-test/spec.md: the lines that judge a run, checked with
# every combination of a few tests, results, selections, and exit codes.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)"

python3 -B - "$root/plugins/atdd-kit-ios/skills/xcode-test/scripts" <<'PY'
import itertools
import os
import sys
import tempfile
import unittest

sys.path.insert(0, sys.argv.pop(1))
import xcode_test

OLD = "AppTests/CartTests/testTotal"
NEW = "AppTests/CartTests/total()"
MANY = "AppTests/CartTests/total(_:)"
NEAR = "AppTests/CartTestsMore/testTotal"
RESULTS = ["Passed", "Failed", "Skipped", "Expected Failure", "unknown"]

# The tests that belong to each selection, written down by hand.
BELONGS = {
    "AppTests": {OLD, NEW, MANY, NEAR},
    "AppTests/CartTests": {OLD, NEW, MANY},
    "AppTests/CartTests/testTotal": {OLD},
    "AppTests/CartTests/testTotal()": {OLD},
    "AppTests/CartTests/total": set(),
    "AppTests/CartTests/total()": {NEW},
    "AppTests/Cart": set(),
}


def lines(code, results, selections):
    tests = [xcode_test.Test(name, result, "") for name, result in results.items()]
    return xcode_test.report(code, tests, list(selections))


def runs():
    """Give each exit code with each result, or no result, of three tests, and a few selections."""
    chosen = [(), *((s,) for s in BELONGS), ("AppTests/Cart", "AppTests/CartTests/total()", "AppTests/CartTests/total")]
    for code, a, b, c, selections in itertools.product([0, 65], *[[None, *RESULTS]] * 3, chosen):
        yield code, {k: v for k, v in ((OLD, a), (NEW, b), (NEAR, c)) if v}, selections


class Judge(unittest.TestCase):
    def test_last_line(self):
        for code, results, selections in runs():
            ran = {name for name, result in results.items() if result != "Skipped"}
            good = (code == 0 and ran and not {"Failed", "unknown"} & set(results.values())
                    and all(BELONGS[s] & ran for s in selections))
            self.assertEqual(lines(code, results, selections)[-1], "Result: passed" if good else "Result: failed",
                             (code, results, selections))

    def test_selections_that_did_not_run(self):
        for code, results, selections in runs():
            ran = {name for name, result in results.items() if result != "Skipped"}
            self.assertEqual([line for line in lines(code, results, selections) if line.startswith("Not run: ")],
                             [f"Not run: {s}" for s in selections if not BELONGS[s] & ran],
                             (code, results, selections))

    def test_counts(self):
        for code, results, selections in runs():
            values = list(results.values())
            failed = values.count("Failed") + values.count("unknown")
            self.assertIn(f"Tests: {values.count('Passed')} passed, {failed} failed, "
                          f"{values.count('Expected Failure')} expected failures, {values.count('Skipped')} skipped",
                          lines(code, results, selections), (code, results, selections))


class Selections(unittest.TestCase):
    def test_both_forms(self):
        self.assertEqual(xcode_test.selections(["test", "-only-testing:A/B", "-scheme", "S", "-only-testing", "C/d()"]),
                         ["A/B", "C/d()"])

    def test_a_list_in_a_file(self):
        with tempfile.TemporaryDirectory() as folder:
            path = os.path.join(folder, "list")
            with open(path, "w", encoding="utf-8") as f:
                f.write("A/B\n\n  \nC/足し算()\n")
            self.assertEqual(xcode_test.selections(["test", f"-only-testing:@{path}", "-only-testing:D"]),
                             ["A/B", "C/足し算()", "D"])

    def test_none(self):
        self.assertEqual(xcode_test.selections(["test", "-scheme", "S", "-skip-testing:A"]), [])


class FailureLines(unittest.TestCase):
    def test_messages(self):
        tests = [xcode_test.Test(OLD, "Failed", "first line\nsecond line"), xcode_test.Test(NEW, "Failed", ""),
                 xcode_test.Test(NEAR, "Passed", "")]
        self.assertEqual([line for line in xcode_test.report(65, tests, []) if line.startswith("Failed: ")],
                         [f"Failed: {OLD}: first line", f"Failed: {NEW}"])


unittest.main()
PY
