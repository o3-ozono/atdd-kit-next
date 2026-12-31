# Show the flow of the task on the page

Working file for this task. Delete it in the commit that completes the task.

## Background

`page.py` builds the page of a spec file from two files: the spec file, and the sheet that the agent writes for the task.
The sheet holds a kind, a title, and up to 5 points to check, each as a table, an output, or a list of steps.
The page shows the points open, one below the other, and the full text of the ACs (acceptance criteria) and the BCs (behavior contracts) in a closed part.
It shows nothing of the PRD (product requirements document), of the Design Doc, or of the tests.

## Goals and non-goals

The goal and the scope are in issue #111. The wait for the approval of the user is the second task in `docs/issues/review-before-tests/tasks.md`.

## Design

The shape of the sheet changes. Everything else of `page.py` stays: its command, its output files, the translations, and the hash of the spec file.

```json
{
  "kind": "Bug fix #12",
  "title": "The cart keeps its items after a failed payment",
  "request": "Keep the items when a payment fails.",
  "why": {"from": "Issue #12", "summary": ["..."], "details": []},
  "how": {"from": "Design Doc", "summary": ["..."], "path": ["Shop", "Payment", "Cart"], "details": []},
  "what": {"summary": ["..."], "all": ["...", "..."], "details": []},
  "test": {"summary": ["..."], "untested": ["..."], "details": []}
}
```

| Key | Meaning |
|---|---|
| `request` | The request of the user in one sentence. |
| `why`, `how`, `what`, `test` | The four sections, always in this order and with the numbers 1 to 4. |
| `from` | Where the section comes from, such as `PRD`, `Design Doc`, or `Issue #12`. |
| `summary` | One to three sentences. The page shows them open. |
| `path` | What works together, in the order in which it runs. The page shows it in one row with arrows. |
| `all` | Conditions that must hold together. The page shows them side by side. |
| `untested` | What no test checks. The key is required, so that an empty list is a statement. |
| `details` | Up to two parts: a table, an output, or a list of steps, in the form that a part has now. The page shows each part closed, with its title as the label. |

The full text of the ACs and the BCs stays in a closed part. It moves to the end of the section `what`.

The page gets three limits that the script holds, because an agent tends to add text:

- `page.py` refuses a section with no sentence or with more than three.
- `page.py` refuses more than two parts in the details of a section.
- `page.py` reports a page whose open text is wider than 1,200 columns, where a full-width character counts as two.

## Alternatives

- The test of each row below the row of a table. The page got longer, and it hid what the user has to look at.
- The four sections as sheets of their own, written by the skills that write the PRD and the Design Doc. Many tasks have neither document, and the atdd skill has to write the sections in any case.
- Headings that depend on the task type, such as "What went wrong" for a bug fix. A page with the same sections in the same order each time is faster to read.
- A form on the page that sends a question. A page that is a local file cannot send one, and the user already talks to the agent in the session.

## Open points

There is none.
