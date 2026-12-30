# Open points

This file belongs to the [optional skills](README.md).

| Point | State |
|---|---|
| How much operation knowledge to keep in the repository | Not decided. See [Open point: how much operation knowledge to keep](ui-and-state.md#open-point-how-much-operation-knowledge-to-keep). |
| A script that checks the screen map against the tests by name | To be decided when the skills and test tools are built. |
| A page that shows the result and the screen for each AC, as the default form of the report | Not decided. Plain text for now. |
| Exclusive use of a simulator when several sessions run tests | To be decided when the test tools are built. |
| How a later run finds the work of an earlier run when the request names no issue and no task list, and the user types the request in other words | Not decided. The flow skill looks for a branch and a task list that hold the words of the request, and no test covers it. See [Taking up a request that an earlier run left](flow.md#taking-up-a-request-that-an-earlier-run-left). |
| How to make sure that the flow skill writes the line of the step after `atdd` | Not decided. In 4 of 4 runs in which the atdd skill took a request to its report, the flow skill did the step `commit` and wrote no line for it. The test of that case did not check the line. See [Taking a request through the flow](flow.md#taking-a-request-through-the-flow). |
| What to write when only question 3 for a design record is yes and the task holds two or more decisions | Not decided. The design skill writes a Design Doc and no ADR for now. |
