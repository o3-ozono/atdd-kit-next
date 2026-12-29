# completion-check

`record.sh` records test results, and `check.sh` decides from the records and the spec file whether a task is complete.

## Assumptions

- An AC belongs to an earlier task when the last commit before the task holds it with the same text, or when it was recorded as red in the records that `record.sh reset` removes.
- `record.sh reset` writes down what stood before the task: the ACs, the BCs, and the assumptions of the spec file in the last commit, and the ACs and the BCs that earlier tasks recorded and that are not committed. An AC or a BC that an earlier task recorded is not committed while the last commit does not hold it with the same ID and the same text.
- `record.sh reset` keeps an AC or a BC of an earlier task that is not committed across later calls only while the spec file holds its ID. The ACs and the BCs in the records that the call itself removes are kept whatever the spec file holds: when the task before was not committed and the current task removes one of its ACs, the page of the current task shows that AC as removed.
- An AC of an earlier task gets the state `earlier`, not `verified`, because the current task did not see it red. It counts only when the command for all tests passes.
- An AC whose text changed belongs to the current task and needs a red record.
- Lines that were added to a recorded test file are accepted only when they were there when another AC, BC, or guard was recorded. A recorded line that was changed or removed still fails the check.
- A guard holds tests of behavior that works before a bug fix and must still work after it. The scripts take an argument of `record.sh guard` that holds a slash as a spec file, and any other argument as the name of a behavior-preserving change.
- A guard counts as recorded before the fix when a test that was recorded as red still fails at that time, or when no test was recorded as red yet.
- A test file is in the last commit when Git finds the file in the last commit with the same content as the file has now. A file that Git does not track, a file with a change that is not committed, and every file of a project without a commit are not in the last commit.
- A guarding test counts as added in the task when a test file of its guard is not in the last commit. The scripts cannot tell which lines of a changed test file hold the guarding test, so this also holds when the guarding test stood before the task and the task added another test to its file.
- The scripts read the last commit at the time of `record.sh guard`. A test file that was committed during the task is in the last commit.
- `record.sh broken` takes the word `guard` in place of an ID. The run then belongs to the guards of the spec file and has no number, because a guard gets its number when `record.sh guard` records it.
- `record.sh guard` looks for the run that `record.sh broken` recorded only after it saw that the command passes and after the condition of AC-6. When one of those two refuses the record, `record.sh guard` prints the message of that one.
- A guard with a name, which `record.sh guard` records for a behavior-preserving change, needs no run of `record.sh broken`.
- `check.sh` says that the tests of a guard failed against broken code whenever `record.sh guard` found the run of `record.sh broken`, also for a guard whose test files are all in the last commit.
- After `record.sh change` recorded a change to a guarding test that the user approved, the row of the guard still says that its tests failed against broken code. That run belongs to the test as it was before the change.
- The tests of the skill run it with `claude -p` on a sample project and judge the files and the transcript of the run. Without the `claude` command they print SKIP and pass. They reuse the verdict of the last run while the plugin, the test, and the model are unchanged.
- An AC whose implementation existed before its test gets its red record from a run against code that is broken on purpose.
- An AC whose test passes before the implementation is recorded as `held`, and `check.sh` shows it with that state. This is possible only when the AC stood before the task and the task changed its text. A new AC always needs red, because nothing else shows that its test can fail.
- A record with `record.sh held` counts as made before the implementation when a test that was recorded as red in the task still fails at that time, or when no test was recorded as red yet.
- `record.sh broken` records a run of a test that fails against code that the agent broke on purpose. The scripts cannot tell why the test fails. `record.sh held` and `record.sh guard` take the recorded run as the sign that the test can fail: the same command passes later with the same test files, so the code changed in between.
- A command passes when it exits with 0. A command could not run when it exits with 126 or 127. A command fails when it exits with any other code.
- Two calls of `record.sh` have the same command when the command is the same string in both. They have the same test files when they name the same paths and each file has the same content in both calls. The order of the paths does not count.
- `record.sh held` looks for the run that `record.sh broken` recorded after the conditions of AC-15 to AC-18. When one of those conditions refuses the record, `record.sh held` prints the message of that condition.
- A BC can be recorded as `held` under the same conditions as an AC, and `record.sh broken` takes the ID of a BC in the same way.
- An ID can carry the number of the issue that introduced it, between its letters and its own number: `AC-12-1` is the first AC of issue 12, and `BC-12-1` its first BC. The form without an issue number, such as `AC-1`, stays valid, for a task without an issue and for the IDs that stand already.
- An ID does not change after it is given. A later task that changes the text of an AC keeps the ID, and an ID without an issue number gets none later.
- `AC-12-1`, `AC-2-1`, `AC-12`, and `AC-1` are four different IDs.
- A name with the number of an issue in front, such as `12-AC-1`, is not an ID. A heading that starts with such a name is not the heading of an AC or a BC.
- The scripts do not check that the issue number is the number of an issue that exists.
- A test file holds an ID when the ID stands in it as a whole: no letter, digit, or hyphen stands right before it, and neither a digit nor a hyphen with a digit stands right after it.
- The settings are the file `.atdd-kit/config.yml` in the project root. They ask for a page when they hold `spec_page: local` or `spec_page: artifact`. Any other value, a file without `spec_page`, and a missing file ask for no page.
- The page of a spec file is the HTML file that `page.py` writes for it under `.atdd-kit/page/`. `page.py` writes the hash of the spec file into the page. The page is current while the spec file still has that hash. Any change to the spec file, also to a line such as `Layer:`, makes the page older than the spec file.
- `record.sh` looks for the page only when it records a test for an AC or a BC, with `red`, `held`, `broken`, or `change`.
- `record.sh` does not check whether the user saw the page, nor in which language it was built.
- The usual conditions of `record.sh` are the ones that apply while the settings ask for no page. For example, `record.sh red` records only a test that fails.
- Python 3 is missing when the command `python3` is not found. The environment variable `ATDD_KIT_PYTHON` names another command to look for instead.
- The kind of an ID is `AC` or `BC`. The issue number of an ID is no part of its kind.
- The folder for temporary files is the folder in which the command `mktemp` creates a file or a folder when it gets no path.
- An entry directly in a folder is a file or a folder whose parent is that folder. What the test command that the caller passes to `record.sh` creates, or what a process that this command starts creates, is not created by `record.sh`.
- `record.sh` keeps the records of a spec file in one file in the folder `.atdd-kit/run/`, the record file. The name of the record file comes from the path of the spec file.
- The path of a file relative to the current folder names the file from the current folder. It starts with `../` when the file is outside the current folder.
- An absolute path may name a file inside the current folder without starting with the value of `$PWD`, because the current folder may be reached through a symbolic link. The scripts compare the folders after they resolve the symbolic links.
- `check.sh` keeps its temporary files in a folder that it creates with one call of the command `mktemp`.
- `check.sh` exits with the code 2 when it stops before it judges the task, as it does for wrong arguments. In that case it writes no line that starts with `Result:`.

## Acceptance criteria

### AC-1
WHEN an AC without a red record stands with the same text in the last commit before the task and the command for all tests passes, `check.sh` SHALL show the AC as `earlier` and answer complete.

Layer: E2E Test (command)

### AC-2
WHEN `record.sh reset` removed the records of an earlier task that was not committed and the command for all tests passes, `check.sh` SHALL show each unchanged AC that was red in that task as `earlier` and answer complete.

Layer: E2E Test (command)

### AC-3
WHEN lines are added to a file that holds a recorded test and another AC is then recorded as red with that file, `check.sh` SHALL keep the AC that was recorded first as `verified`.

Layer: E2E Test (command)

### AC-4
WHEN the guarding tests that were recorded for a spec file still pass unchanged after the fix, `check.sh` SHALL show the guard as `verified` next to the ACs and answer complete.

Layer: E2E Test (command)

### AC-5
IF a guarding test of the spec file fails after the fix or was changed after it was recorded, THEN `check.sh` SHALL show the guard as `FAIL` and answer not complete.

Layer: E2E Test (command)

### AC-6
IF every test that was recorded as red for the spec file passes already, THEN `record.sh guard` SHALL record nothing and say that the guard must come before the fix.

Layer: E2E Test (command)

### AC-7
WHEN the test of an AC and a guarding test are in one file and each was recorded after its lines were added, `check.sh` SHALL show both as `verified`.

Layer: E2E Test (command)

### AC-8
WHEN a change to a guarding test that the user approved is recorded with `record.sh change`, `check.sh` SHALL show the guard as `verified` and say that it changed after it was recorded.

Layer: E2E Test (command)

### AC-9
WHEN the atdd skill fixes a bug and the fix could break a behavior that works now, the skill SHALL record a guard for that behavior before the fix.

Layer: E2E Test (claude -p)

### AC-10
WHEN the atdd skill adds a guarding test, the skill SHALL break the code on purpose, record the failing run of that test with `record.sh broken`, restore the code, record the guard with `record.sh guard`, and list the guarded behavior in the report.

Layer: E2E Test (claude -p)

### AC-11
IF the atdd skill can write no test that decides an AC, THEN the skill SHALL ask the user whether to leave that AC without a test, and SHALL write a `Not verified:` line for that AC only after the user agrees.

Layer: E2E Test (claude -p)

### AC-12
WHEN an AC stood before the task, the task changed its text, `record.sh broken` recorded a run for that AC with the same command and the same test files, and the command passes before the implementation, `record.sh held` SHALL record the test of that AC.

Layer: E2E Test (command)

### AC-13
WHEN the test of an AC that was recorded with `record.sh held` passes with unchanged test files, `check.sh` SHALL show the AC as `held` and SHALL answer complete when no other AC or guard fails and the command for all tests passes.

Layer: E2E Test (command)

### AC-14
IF the test of an AC that was recorded with `record.sh held` fails or was changed after it was recorded, THEN `check.sh` SHALL show the AC as `FAIL` and answer not complete.

Layer: E2E Test (command)

### AC-15
IF the task changed the text of an AC and the command of its test fails, THEN `record.sh held` SHALL record nothing and say that the test is recorded with `record.sh red`.

Layer: E2E Test (command)

### AC-16
IF the AC did not stand before the task, THEN `record.sh held` SHALL record nothing and say that a new AC needs red.

Layer: E2E Test (command)

### AC-17
IF the AC stands with the same text as before the task, THEN `record.sh held` SHALL record nothing and say that the AC needs no record.

Layer: E2E Test (command)

### AC-18
IF at least one test was recorded as red in the task and every such test passes, THEN `record.sh held` SHALL record nothing and say that an AC is recorded as held before the implementation.

Layer: E2E Test (command)

### AC-19
WHEN a change to the test of an AC with a `held` record that the user approved was recorded with `record.sh change`, and the test passes with test files unchanged since then, `check.sh` SHALL show the AC as `held` and say that the test changed after it was recorded.

Layer: E2E Test (command)

### AC-20
WHEN the atdd skill changes the text of an AC that stood before the task and the acceptance test of that AC passes before the implementation, the skill SHALL break the code on purpose, record the failing run of the test with `record.sh broken`, restore the code, record the AC with `record.sh held`, and name the AC as `held` in the report.

Layer: E2E Test (claude -p)

### AC-21
WHEN the ID of an AC or a BC in the spec file carries an issue number, such as `AC-12-1`, and a test file holds that ID, `record.sh` SHALL record the test for that ID.

Layer: E2E Test (command)

### AC-22
WHEN a test was recorded as red for an ID that carries an issue number, such as `AC-12-1`, and passes with unchanged test files, `check.sh` SHALL show that ID as `verified`.

Layer: E2E Test (command)

### AC-23
IF the test files hold the ID only as a part of another ID, such as `AC-12` inside `AC-12-1` or `AC-12-1` inside `AC-12-10`, THEN `record.sh` SHALL record nothing and say that no test file names the ID.

Layer: E2E Test (command)

### AC-24
WHILE the spec file holds IDs with and without an issue number, such as `AC-12-1` and `AC-1`, `check.sh` SHALL show one row for each ID, each with its own state.

Layer: E2E Test (command)

### AC-25
IF the ID given to `record.sh` has neither the form `AC-<n>` or `BC-<n>` nor the form `AC-<issue>-<n>` or `BC-<issue>-<n>`, as `12-AC-1` has neither, THEN `record.sh` SHALL record nothing and print an example of each of the two forms.

Layer: E2E Test (command)

### AC-26
WHEN the request names an issue number, the atdd skill SHALL write the ID of each AC and each BC that it adds in the form `AC-<issue>-<n>` or `BC-<issue>-<n>` with that number as `<issue>`, and SHALL leave the IDs that stand in the spec file as they are.

Layer: E2E Test (claude -p)

### AC-6-1
WHILE the settings ask for a page, IF no page of the spec file exists, THEN `record.sh` SHALL record nothing for an AC or a BC, say that the page is missing, and print a command line that runs `page.py` on the spec file and leaves a current page.

Layer: E2E Test (command)

### AC-6-2
WHILE the settings ask for a page, IF the page of the spec file is older than the spec file, THEN `record.sh` SHALL record nothing for an AC or a BC, say that the page is older than the spec file, and print a command line that runs `page.py` on the spec file and leaves a current page.

Layer: E2E Test (command)

### AC-14-1
IF the ID that `record.sh held` gets carries an issue number and did not stand before the task, THEN `record.sh held` SHALL record nothing and print a message that holds `A new AC needs red` for an AC and `A new BC needs red` for a BC.

Layer: E2E Test (command)

### AC-21-1
WHEN the command that `record.sh broken` gets fails, `record.sh broken` SHALL record the run for the ID and print a message that contains the text `record.sh held`.

Layer: E2E Test (command)

### AC-21-2
IF the command that `record.sh broken` gets passes, THEN `record.sh broken` SHALL record nothing and say that the test does not fail against the broken code.

Layer: E2E Test (command)

### AC-21-3
IF the command that `record.sh broken` gets could not run, THEN `record.sh broken` SHALL record nothing and say that the command could not run.

Layer: E2E Test (command)

### AC-21-4
IF an AC stood before the task, the task changed its text, the command of its test passes before the implementation, and `record.sh broken` recorded no run for that AC with the same command and the same test files, THEN `record.sh held` SHALL record nothing and print a message that contains the text `record.sh broken`.

Layer: E2E Test (command)

### AC-32-1
WHEN `record.sh broken` gets the word `guard` in place of an ID and the command that it gets fails, `record.sh broken` SHALL record the run for the guards of the spec file and print a message that contains the text `record.sh guard`.

Layer: E2E Test (command)

### AC-32-2
IF `record.sh broken` gets the word `guard` in place of an ID and the command that it gets passes, THEN `record.sh broken` SHALL record nothing and say that the test does not fail against the broken code.

Layer: E2E Test (command)

### AC-32-3
IF `record.sh broken` gets the word `guard` in place of an ID and the command that it gets could not run, THEN `record.sh broken` SHALL record nothing and say that the command could not run.

Layer: E2E Test (command)

### AC-32-4
WHEN a test file that `record.sh guard` gets for a spec file is not in the last commit, `record.sh broken` recorded a run for the guards of that spec file with the same command and the same test files, and the command passes before the fix, `record.sh guard` SHALL record the guard.

Layer: E2E Test (command)

### AC-32-5
IF a test file that `record.sh guard` gets for a spec file is not in the last commit, the command passes before the fix, and `record.sh broken` recorded no run for the guards of that spec file with the same command and the same test files, THEN `record.sh guard` SHALL record nothing, name each test file that is not in the last commit, and print a message that contains the text `record.sh broken`.

Layer: E2E Test (command)

### AC-32-6
WHEN `record.sh guard` recorded a guard for a spec file after `record.sh broken` had recorded a run for the guards of that spec file with the same command and the same test files, `check.sh` SHALL say in the row of that guard that its tests failed against broken code.

Layer: E2E Test (command)

### AC-48-1
WHEN `record.sh` runs as `record.sh red`, `record.sh broken`, `record.sh held`, `record.sh guard`, or `record.sh change`, `record.sh` SHALL create no entry directly in the folder for temporary files other than the entries that the command `mktemp` creates, and SHALL leave no entry that it created there when it exits.

Layer: E2E Test (command)

### AC-48-3
IF each call of the command `mktemp` fails while `record.sh` runs as `record.sh red`, `record.sh broken`, `record.sh held`, `record.sh guard`, or `record.sh change`, THEN `record.sh` SHALL run no test command, SHALL record nothing, and SHALL exit with a code other than 0.

Layer: E2E Test (command)

### AC-50-1
WHEN `record.sh` or `check.sh` gets a spec file as an absolute path, the script SHALL read and write the records of the spec file in the same record file as when it gets the path of that spec file relative to the current folder.

Layer: E2E Test (command)

### AC-50-2
WHEN `record.sh` gets a test file as an absolute path, `record.sh` SHALL write the path of the test file relative to the current folder into the record.

Layer: E2E Test (command)

### AC-52-1
IF the call of the command `mktemp` with which `check.sh` creates its folder for temporary files fails, THEN `check.sh` SHALL run no recorded command, SHALL NOT run the command for all tests, SHALL write to the standard error a line that starts with `check.sh:` and holds the text `cannot create a folder for temporary files`, SHALL write no line that starts with `Result:`, and SHALL exit with the code 2.

Layer: E2E Test (command)

### AC-69-1
WHEN an AC or a BC stood at the start of any earlier task, the last commit holds the spec file without it, and `record.sh reset` starts a new task, `page.py` SHALL not count that AC or BC as removed and SHALL not show its ID on the page.

Layer: E2E Test (command)

### AC-69-2
WHEN a task changes the text of an AC to a text that the AC had in any commit before the last commit, the last commit holds the AC with another text, and `record.sh reset` starts the task, `check.sh` SHALL show the AC as `FAIL` with the words "text changed" in its row.

Layer: E2E Test (command)

## Behavior contracts

### BC-1 record a guard for a spec file
- Precondition: the command passes, a test that was recorded as red still fails or none was recorded, and either every test file is in the last commit or `record.sh broken` recorded a run for the guards of the spec file with the same command and the same test files.
- Postcondition: `check.sh` lists one more guard for the spec file.
- Invariant: after a guarding test was added and recorded, each AC that was `verified` is still `verified`, and no AC without a red record is `verified`.
- Invariant: for a spec file, `record.sh guard` never records a guard with a test file that is not in the last commit unless `record.sh broken` recorded a run for the guards of that spec file with the same command and the same test files.
- Invariant: `check.sh` never says that the tests of a guard failed against broken code unless `record.sh guard` found such a run when it recorded the guard.

Check: examples
ACs in range: AC-4, AC-5, AC-7, AC-32-4, AC-32-6
ACs out of range: AC-6, AC-32-5

### BC-2 record an AC as held
- Precondition: the AC stood before the task with another text, `record.sh broken` recorded a run for the AC with the same command and the same test files, the command passes, and a test that was recorded as red in the task still fails or none was recorded.
- Postcondition: `check.sh` shows the AC as `held` while its test passes and its test files are unchanged since `record.sh held` recorded them.
- Invariant: an AC that is new in the task is never `held`, an AC without a `held` record is never `held`, and `record.sh held` never records an AC for which `record.sh broken` recorded no run with the same command and the same test files.

Check: examples
ACs in range: AC-12, AC-13, AC-14, AC-19
ACs out of range: AC-15, AC-16, AC-17, AC-18, AC-21-4

### BC-3 read an ID
- Precondition: the ID is `AC-<n>` or `BC-<n>`, or `AC-<issue>-<n>` or `BC-<issue>-<n>`, where `<n>` and `<issue>` are each one or more digits.
- Postcondition: `record.sh` and `check.sh` take the whole ID, with the issue number, as one name.
- Invariant: two IDs that differ in the issue number, in the letters, or in the number never share a record or a row.

Check: examples
ACs in range: AC-21, AC-22, AC-23, AC-24
ACs out of range: AC-25

### BC-6-1 record a test for an AC or a BC
- Precondition: the settings ask for no page, or Python 3 is missing, or the page of the spec file is current.
- Postcondition: `record.sh` records the test or refuses it under its usual conditions.
- Invariant: while the settings ask for a page and Python 3 is found, `record.sh` writes no record of an AC or a BC for a spec file whose page is missing or older than the spec file.

Check: examples
ACs out of range: AC-6-1, AC-6-2
