# subagents

## Definitions

- The settings file is the file `.atdd-kit/config.yml` in the root folder of the project. The line of a key is a line of the settings file that starts with the key and a colon.
- The main conversation is the agent that runs the atdd skill. A subagent is an agent that the main conversation starts with the tool `Agent` of Claude Code. It does not see the conversation, it cannot ask the user a question, and its last text is the result of the call.
- The four agent keys are `agent_research`, `agent_ac_reading`, `agent_implementation`, and `agent_skills`.
- A model name is `haiku`, `sonnet`, `opus`, or `fable`. A model value is `session` or a model name.
- A name of a skill is `<skill>` or `<plugin>:<skill>`. Each part holds one or more of the characters `a` to `z`, `A` to `Z`, `0` to `9`, `-`, and `_`, and no other character. The word `none` is not a name of a skill.
- A value is valid for `agent_research`, for `agent_ac_reading`, and for `agent_implementation` when it is `none` or a model value.
- A value is valid for `agent_skills` when it is `none`, or one or more entries with a comma between each two entries, where no two entries hold the same name. An entry is a name of a skill, one or more spaces, and a model value. Spaces around an entry do not count.
- The saved form of a valid value is the value without the spaces around it. For entries, it is the entries in the given order, each with one space between the name and the model value, and with a comma and one space between each two entries.
- An agent key is missing when the settings file holds no line of it, or when the settings file does not exist. An agent key is not valid when the settings file holds two or more lines of it, or one line whose value is not valid for it.
- The default of `agent_ac_reading` is `haiku`. The default of each other agent key is `none`.
- The effective value of an agent key that is not missing and is valid is the saved form of the value in its line. The effective value of a missing agent key is its default.
- A scene is a piece of work of the atdd skill that can go to a subagent. There are four kinds: `research`, `ac-reading`, `implementation`, and `skill <name>`, where `<name>` is a name of a skill.
- The research is the reading of the code and the documents of the project that the ACs of a request depend on. The AC reading is the reading of the ACs and the BCs of a request by a reader that does not know the conversation. The implementation is the work from the moment at which `record.sh` has recorded red for every AC and every BC of the request until the tests of those ACs and BCs pass.
- The key of the scene `research` is `agent_research`, of `ac-reading` it is `agent_ac_reading`, of `implementation` it is `agent_implementation`, and of `skill <name>` it is `agent_skills`.
- The value of a scene `research`, `ac-reading`, or `implementation` is the effective value of its key. The value of a scene `skill <name>` is the model value in the entry of `<name>` in the effective value of `agent_skills`, and `none` when there is no such entry.
- A scene launch is a call of the tool `Agent` whose parameter `description` is `atdd-kit <scene>`, such as `atdd-kit research` or `atdd-kit skill my-plugin:review`.
- A scene launch agrees with the settings when both of these hold: its parameter `subagent_type` is `general-purpose` or missing; and the value of its scene is a model name and its parameter `model` is that name, or the value of its scene is `session` and it has no parameter `model`.
- The nineteen keys are the four agent keys, `flow_before`, `flow_after`, `flow_issue`, `flow_until`, `spec_language`, `spec_dir`, `e2e_skill`, `gui_test`, `test_runner`, `test_command`, `test_select_command`, `pbt_library`, `spec_page`, `spec_approval`, and `writing_check`.
- The comment of a key is a group of lines of the settings file, one directly below the other, that all start with `#`. The first line starts with `# <key>: ` and gives the meaning of the key. The last line is `#   Example: <key>: <value>`, where `<value>` is a value that the key can have.
- `agents.sh`, `examples.sh`, `flow.sh`, `steps.sh`, `record.sh`, and `check.sh` are scripts of the atdd skill, in `plugins/atdd-kit/skills/atdd/scripts/`. They run in the root folder of the project.
- The flow, the steps of the flow, a step line, the first step line, the next step line, a proposal, a question tool, the report, and a run of the atdd skill have the meaning that `specs/flow/spec.md` gives them.
- The plugin refuses a call when a hook of the atdd skill returns the decision `deny` for it. Claude Code then does not run the call and gives the agent the reason.

## Acceptance criteria

### AC-105-1
WHEN `agents.sh show` runs while each of the four agent keys is missing or has one line with a valid value, `agents.sh` SHALL print to the standard output one line `<key>: <effective value>` for each of the four agent keys, in the order `agent_research`, `agent_ac_reading`, `agent_implementation`, `agent_skills`, and nothing else, exit with the code 0, and neither create nor change the settings file.

Layer: E2E Test (command)

### AC-105-2
IF `agents.sh show` runs while one or more of the four agent keys is not valid, THEN `agents.sh` SHALL print nothing to the standard output, write to the standard error one line that starts with `agents.sh: not valid: <key>:` for each agent key that is not valid, and exit with the code 1.

Layer: E2E Test (command)

### AC-105-3
WHEN `agents.sh set <key> <value>` runs with one of the four agent keys and a value that is valid for that key, `agents.sh` SHALL write the line `<key>: <saved form of the value>` to the settings file, in the place of the first line of that key when the file holds one, directly below the comment of that key when the file holds that comment and no line of the key, and as a new last line otherwise, remove every other line of that key, create the settings file when it does not exist, print the line `saved <key>: <saved form of the value>` to the standard output, and exit with the code 0.

Layer: E2E Test (command)

### AC-105-4
IF `agents.sh set` runs with a key that is not one of the four agent keys, or with a value that is not valid for the key, THEN `agents.sh` SHALL leave the settings file as it is, create no settings file, write a line that starts with `agents.sh:` to the standard error, and exit with the code 2.

Layer: E2E Test (command)

### AC-105-5
WHEN `examples.sh` runs, `examples.sh` SHALL add the comment of each of the nineteen keys for which the settings file holds no line that starts with `# <key>: `, directly above the first line of that key when the file holds one and at the end of the file otherwise, create the settings file when it does not exist, and exit with the code 0.

Layer: E2E Test (command)

### AC-105-6
The comment that `examples.sh` adds for `agent_research`, for `agent_ac_reading`, and for `agent_implementation` SHALL name the values `none`, `session`, `haiku`, `sonnet`, `opus`, and `fable`, the comment that it adds for `agent_skills` SHALL name the value `none`, the form `<skill> <model value>` of an entry, and the model values `session`, `haiku`, `sonnet`, `opus`, and `fable`, and each of these four comments SHALL name the default of its key.

Layer: E2E Test (command)

### AC-105-7
IF the agent of a session that runs the atdd skill makes a scene launch that does not agree with the settings, THEN the plugin SHALL refuse the call with a reason that holds the key of the scene and the value of the scene.

Layer: Integration Test (command)

### AC-105-8
WHILE neither the first step line nor the next step line waits in the session, WHEN the agent of a session that runs the atdd skill makes a scene launch that agrees with the settings, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-105-9
WHEN the agent of a session that runs the atdd skill calls the tool `Agent` with a `description` that does not start with `atdd-kit `, the plugin SHALL not refuse the call.

Layer: Integration Test (command)

### AC-105-10
IF the agent of a session that runs the atdd skill makes a scene launch while the key of the scene is not valid, THEN the plugin SHALL refuse the call with a reason that holds the text `not valid: <key>:`.

Layer: Integration Test (command)

### AC-105-11
IF the agent of a session that runs the atdd skill calls the tool `Agent` with a `description` that starts with `atdd-kit ` and the call is not a scene launch, THEN the plugin SHALL refuse the call with a reason that holds the four texts `atdd-kit research`, `atdd-kit ac-reading`, `atdd-kit implementation`, and `atdd-kit skill <name>`.

Layer: Integration Test (command)

### AC-105-12
WHILE the first step line or the next step line waits in the session, WHEN the agent of the session makes a scene launch of `skill <name>`, the plugin SHALL refuse the call when it would refuse a call of the tool `Skill` with the name `<name>` at that moment, with the same reason, also when the scene launch agrees with the settings.

Layer: Integration Test (command)

### AC-105-13
WHEN the atdd skill takes a request that adds a behavior to a program of the project through the step `atdd` while the four agent keys are missing, the atdd skill SHALL make one scene launch of `ac-reading` with the model `haiku` before it records red for the first AC, make no other call of the tool `Agent`, ask the user no question about subagents, and leave the settings file as it is.

Layer: E2E Test (claude -p)

### AC-105-14
WHEN the atdd skill takes a request that adds a behavior to a program of the project through the step `atdd` while the value of the scene `ac-reading` is `none`, the atdd skill SHALL make no scene launch of `ac-reading`, and the report SHALL say that nobody read the ACs without context.

Layer: E2E Test (claude -p)

### AC-105-15
WHEN the atdd skill takes a request that adds a behavior to a program of the project through the step `atdd` while the value of the scene `research` is a model value, the atdd skill SHALL make one scene launch of `research` that the plugin does not refuse before it writes the spec file.

Layer: E2E Test (claude -p)

### AC-105-16
WHEN the atdd skill takes a request that adds a behavior to a program of the project through the step `atdd` while the value of the scene `implementation` is a model value, the atdd skill SHALL make a scene launch of `implementation` that the plugin does not refuse after `record.sh` has recorded red for every AC and every BC of the request, and the main conversation SHALL change no file of the project between the last record of any kind that `record.sh` makes before that scene launch and the return of that scene launch.

Layer: E2E Test (claude -p)

### AC-105-17
Whatever the values of the scenes are, every call of `record.sh` and `check.sh` for a request SHALL be a call of the main conversation.

Layer: E2E Test (claude -p)

### AC-105-18
IF a scene launch of `implementation` returns while the test of an AC of the request fails, THEN the main conversation SHALL go on with the implementation, change no line of a recorded test, and bring `check.sh` to print `Result: complete`.

Layer: E2E Test (claude -p)

### AC-105-19
WHEN the atdd skill takes a request through a step `skill <name>` of the flow while the value of the scene `skill <name>` is a model value, the atdd skill SHALL make a scene launch of `skill <name>` that the plugin does not refuse, and the subagent of that launch SHALL call the skill `<name>` with the tool `Skill`, and the main conversation SHALL not call it.

Layer: E2E Test (claude -p)

### AC-105-20
WHEN the atdd skill takes a request through a step `skill <name>` of the flow while the value of the scene `skill <name>` is `none`, the main conversation SHALL call the skill `<name>` with the tool `Skill`.

Layer: E2E Test (claude -p)

### AC-105-21
IF the result of a scene launch of `skill <name>` holds a question to the user, THEN the main conversation SHALL ask the user that question and give the answer to a subagent that goes on with the skill `<name>`.

Layer: E2E Test (claude -p)

### AC-105-22
IF the value of a scene is a model value and the session offers no tool `Agent`, THEN the main conversation SHALL do the work of that scene, except for the scene `ac-reading`, and the report SHALL say that no subagent did the work of the scene.

Layer: E2E Test (claude -p)

### AC-105-23
WHEN the atdd skill shows the user a proposal, the atdd skill SHALL show the user the effective value of each agent key in the same reply or in the same call of the question tool, and SHALL ask one question about the proposal and the four agent keys together.

Layer: E2E Test (claude -p)

### AC-105-24
WHEN the user accepts a proposal, the atdd skill SHALL save the effective value of each of the four agent keys with `agents.sh set` and SHALL run `examples.sh`, so that the settings file holds the comment of each of the nineteen keys.

Layer: E2E Test (claude -p)

### AC-105-25
WHEN the atdd skill starts while the flow is decided, with a request that gives in free text a new value for one or more of the four agent keys, the atdd skill SHALL save those keys, leave every line that is a line of another key as it is, run `examples.sh`, show the user the effective value of each agent key after the change, and ask the user no question.

Layer: E2E Test (claude -p)

### AC-105-26
IF the atdd skill starts with a request for work while the flow is decided and an agent key is not valid, and the request gives no new value for that key, THEN the atdd skill SHALL ask the user one question that names the key, and SHALL do the work of no step and change no file of the project until the user answers.

Layer: E2E Test (claude -p)

## Behavior contracts

### BC-105-1 write one key with agents.sh set
- Precondition: the key is one of the four agent keys, and the value is valid for the key.
- Postcondition: the settings file holds exactly one line of the key, and that line is `<key>: <saved form of the value>`.
- Postcondition: the lines of the settings file that are not lines of the key are the same as before the call, in the same order.
- Postcondition: when each other agent key is missing or has one line with a valid value, `agents.sh show` prints the line `<key>: <saved form of the value>`.

Check: examples
ACs in range: AC-105-3
ACs out of range: AC-105-4

### BC-105-2 add the comments with examples.sh
- Precondition: the settings file can be written, or it does not exist and its folder can be created.
- Postcondition: the settings file holds, for each of the nineteen keys, exactly one line that starts with `# <key>: `, when it held no more than one such line before the call.
- Postcondition: the lines of the settings file that the call did not add are the same as before the call, in the same order, and each line that the call added is empty or starts with `#`.
- Postcondition: a second call leaves the settings file as it is.
- Invariant: the call changes neither what `flow.sh show` prints nor what `agents.sh show` prints.

Check: examples
ACs in range: AC-105-5, AC-105-6

### BC-105-3 decide about a call of the tool Agent
- Precondition: the event is a JSON object of Claude Code for a call of the tool `Agent`, and neither the first step line nor the next step line waits in the session.
- Postcondition: the call is refused exactly when its `description` starts with `atdd-kit ` and it is not a scene launch that agrees with the settings.
- Postcondition: the hook exits with the code 0.
- Invariant: the call creates, changes, and removes no file of the project.

Check: examples
ACs in range: AC-105-7, AC-105-8, AC-105-9, AC-105-10, AC-105-11
ACs out of range: AC-105-12
