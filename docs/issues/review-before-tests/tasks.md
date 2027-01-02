# Tasks of the review before the tests

AC is short for acceptance criteria, and one AC is one condition that the finished task must satisfy. A BC (behavior contract) holds the terms of one operation. A PRD (product requirements document) states the problem and the goal of a request.

- [x] The page of the ACs shows the flow of the task as a summary, from the request to the tests
- [x] The atdd skill writes no test and no code before the user has approved the ACs and the BCs

## Request

The user reviews the ACs and the BCs of each task before the agent goes on.
The atdd skill tells the user where the page is and goes on without an answer, up to the merge when the flow says so.
The ACs alone are not enough to judge a task: the user also needs a summary of the PRD, of the Design Doc, and of the way the task is tested.
The user does not check each test. They check whether the flow as a whole looks right, look closer where something feels wrong, and ask the agent about it.

## Answers

- Which projects wait for the approval? All of them, unless the settings of a project say that the agent goes on without it.
- Which form does the page have? One page with the request at the top and four numbered steps below it: why, how it is built, what must hold, and how it is tested. Each step is one to three lines, and its details stay closed until the user opens them. The user asks about a step by its number.
- What does not belong on the page? A list of the single tests. It makes the page long, and the user no longer sees what to look at.
