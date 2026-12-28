# Rules shared by the optional skills

This file belongs to the [optional skills](README.md).

- The skills for a PRD, for design records, and for UI and state start with a check that decides whether the artifact is needed. If it is not needed, they write nothing.
- Do not wait for approval of a PRD, a Design Doc, an ADR, or a mock. Ask the user only the open points.
- Write a PRD, a Design Doc, and an ADR in the language that the project settings give for spec files.
- Call the artifacts PRD, Design Doc, and ADR.

Why: The default is to write nothing, because most tasks need no document beyond the spec file.
Putting the check first in each skill keeps the atdd skill free of these decisions.

Source: Original.
[Atlassian][atlassian] lists a required sign-off from all teams before work starts among the anti-patterns of requirements documents.

[atlassian]: https://www.atlassian.com/agile/product-management/requirements "Atlassian, What is a Product Requirements Document (PRD)?"
