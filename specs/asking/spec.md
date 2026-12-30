# asking

## Definitions

- A question tool is a tool of the session with which the agent asks the user a question and receives the answer of the user, such as `AskUserQuestion` in Claude Code. The session offers a question tool when the agent can call one in the session.
- A run is one turn of the agent: from a message of the user to the end of the reply to that message. An answer that the question tool returns does not end the run.
- The texts of a run are what the agent writes to the user in the run outside the calls of tools.
- A text holds a question when the character `?` or the character `？` stands anywhere in it.
- A call of the question tool holds one question when its arguments hold exactly one item in the list `questions`.
- A PRD is the product requirements document that the prd skill writes. It has five items: the problem, the goal, the non-goals, what must not happen, and the open points. An item is missing while neither the request nor an answer of the user states it.
- The two options without content are an option with the label `None` and an option with the label `Not decided yet`. The labels are in the language of the conversation.
- An ADR is an architecture decision record: a Markdown file whose name is a number, a hyphen, and a short title, such as `0003-prices-in-yen.md`. A folder holds ADRs when one or more such files are directly in it.
- A question of the design-doc skill is a point on which the skill needs the answer of the user before it goes on. It has two kinds: which folder to use while two or more folders of the project hold ADRs, and an open point that a person must decide.

## Acceptance criteria

### AC-81-3
WHERE the session offers a question tool, WHEN the prd skill asks the user about a missing item of the PRD, the prd skill SHALL ask in a call of the question tool that holds one question, and no text of that run SHALL hold a question.

Layer: E2E Test (claude -p)

### AC-81-6
WHERE the session offers a question tool, WHEN the prd skill asks the user about a missing item of the PRD, the prd skill SHALL give in the call of the question tool the two options without content and no other option.

Layer: E2E Test (claude -p)

### AC-81-4
WHERE the session offers a question tool, WHEN the design-doc skill has a question of the design-doc skill, the design-doc skill SHALL ask it in a call of the question tool in that run, and no text of that run SHALL hold a question.

Layer: E2E Test (claude -p)

### AC-81-5
WHERE the session offers a question tool, WHEN the design-doc skill asks which folder to use while two or more folders of the project hold ADRs, the design-doc skill SHALL give, in the arguments of the call of the question tool, the path of each of those folders from the root folder of the project, with or without a slash at its end.

Layer: E2E Test (claude -p)
