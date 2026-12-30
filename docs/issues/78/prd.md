# flow skill

## Problem

A person who uses the atdd-kit plugin drives each request by hand.
They decide which skill to call and in what order, and no skill says what comes next: the prd skill and the design-doc skill end after they write their file, and the atdd skill ends with its report.
Commits, pull requests, merging, and releasing are left to the person.

Projects differ in the documents they write and in the skills they use, so one fixed order of skills does not fit every project.

## Goal

The person types one command with a request, and the request goes from a first conversation about its open points to a merge or a release.

- At each step, the skill says which step it is in and which step comes next.
- The first time the skill runs in a project, the flow of the project is decided: which skills run, and how far the skill goes on its own.
- A second skill changes the flow later.

## Non-goals

- There is none.

## What must not happen

- The skill does something that the user did not intend. It merges when the project left merging to a person, or it stops before the merge when the project set it to merge on its own.
- The skill goes on while the project has not decided what it does, and does something unexpected as a result.

## Open points

- There is none.
