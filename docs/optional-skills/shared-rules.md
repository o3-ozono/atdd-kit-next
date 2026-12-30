# Rules shared by the optional skills

This file belongs to the [optional skills](README.md).

- The skills for a PRD (product requirements document), for design records, and for UI and state start with a check that decides whether the artifact is needed. If it is not needed, they write nothing.
- Do not wait for approval of a PRD, a Design Doc, an ADR (architecture decision record), or a mock. Ask the user only the open points.
- Ask with the question tool of the session when it offers one, as the methodology says, see [Use the question tool of the session for questions](../methodology/rules.md#use-the-question-tool-of-the-session-for-questions).
- Write a PRD, a Design Doc, and an ADR in the language that the project settings give for spec files, in which the atdd skill writes the acceptance criteria. Keep the headings of the items and the status of an ADR in English in every language.
- When the project settings give no language, write in the language of the request. Do not ask for the language and do not save one.
- Call the artifacts PRD, Design Doc, and ADR.

Why: The default is to write nothing, because most tasks need no document beyond the spec file.
Putting the check first in each skill keeps the atdd skill free of these decisions.
Headings in English name the same item in every language, as the headings of a spec file do.
The setting of the language belongs to the atdd skill, which asks for it when it writes the first spec file.

Source: Original.
[Atlassian][atlassian] lists a required sign-off from all teams before work starts among the anti-patterns of requirements documents.

[atlassian]: https://www.atlassian.com/agile/product-management/requirements "Atlassian, What is a Product Requirements Document (PRD)?"
