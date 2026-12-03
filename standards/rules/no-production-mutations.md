---
description: Never run commands that can change records, metadata, or org state in Salesforce production. Sandboxes and scratch orgs are allowed.
alwaysApply: true
---

# No production mutations

Applies whenever you run, suggest, or script Salesforce CLI (`sf`, `sfdx`) commands or Salesforce API calls against an org. Ignore it for work that has nothing to do with Salesforce.

Sandbox, scratch, and other non-production orgs may be used for Apex, data commands, deploys, and jobs when that is the task.

**Production is forbidden.** Do not run any command, script, or API call that can create, update, delete, or otherwise change records, metadata, or org state in production.

If the project lists its production org alias, username, or org ID (for example in a repo-local rule or `AGENTS.md`), treat any match as production.

## Before every org command

1. Resolve the effective target: `--target-org` / `-o`, else `SF_TARGET_ORG`, else local then global `target-org` config. For npm or shell scripts that call `sf`, check which org they use.
2. If not proven non-production, run `sf data query -q "SELECT Id, IsSandbox FROM Organization" -o <org>` (this read is always allowed).
3. Treat the org as production when `IsSandbox` is false, the org ID / alias / username matches a known production identifier, or the instance URL is `*.my.salesforce.com` without `.sandbox.` or `.scratch.`.
4. If you cannot prove the org is non-production, do not run the command.

## Never do this against production

Even if asked in the same session:

- `sf project deploy start` (including quick deploys), `sf package install`, destructive changes
- `sf apex run`, anonymous Apex, or executing a class, batch, queueable, or schedulable
- `sf data create|update|delete|upsert|import` and their `bulk` variants
- `sf org assign permset`, `sf user create`, `sf user password generate`
- `sf apex tail log` or anything that creates TraceFlag / DebugLevel records
- REST, Tooling, Composite, Metadata, or SOAP calls that write
- Anything that publishes platform events, sends email, or triggers callouts
- `sf config set target-org` (or any default-org change) to production
- Putting a production access token in a command

Read-only production queries (`sf data query`, `sf project retrieve`, and other pure reads) only when the user explicitly asks to read production and the command has no write path.

If asked to change production, stop. Do not execute it. Say that a person has to run it through the team's approved release process.
