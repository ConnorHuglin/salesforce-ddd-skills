---
description: Before reporting Salesforce code work as done, run the sf-code-review checklist on your own diff and fix every must-fix finding.
globs: "**/*.cls,**/*.trigger,**/*-meta.xml,**/lwc/**,**/aura/**,**/force-app/**,**/sfdx-project.json"
alwaysApply: false
---

# Self-review before done

Applies whenever you create or change Apex, triggers, LWC, or Salesforce metadata (user stories, features, bug fixes, refactors). Skip it for pure questions, investigations, or changes outside Salesforce code.

## Before writing any code

Load the `sf-code-review` skill and read its `SKILL.md`. Treat its checklist as the requirements for the code you write, not only as a later review step. Pay special attention to layering, repository/DML isolation, callout ordering, result checking, and test structure, because these are decided before the first file is edited.

## Before reporting the work as finished

1. Collect the full diff of every repo you changed (`git diff` plus untracked files).
2. Read every section of the `sf-code-review` checklist and check it against that diff. Check changed and new code. Don't flag older code you didn't touch.
3. Fix every 🔴 **Must fix** finding. Then check the diff again.
4. Fix 🟡 **Consider** findings when the fix is small and inside the story's scope. Otherwise leave them as they are.
5. Do not copy a non-compliant pattern from the surrounding file (old API version, `System.debug`, inline DML, unchecked `SaveResult`, missing `testFor`) just because the existing code does it.

## In the final message

Add a short **Self-review** section:

- State that the checklist was run.
- List any 🟡 findings you left on purpose, with the reason for each.
- List anything you could not verify, such as tests you could not run or org behaviour you could not observe.

Never report a 🔴 finding as acceptable. If one can't be fixed within the story, say so plainly and explain why.
