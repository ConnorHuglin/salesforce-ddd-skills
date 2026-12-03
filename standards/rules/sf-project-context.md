---
description: Salesforce project context (rule layering, how to discover namespaces and package dependencies, API version, deployment policy). Applies to Salesforce source files.
globs: "**/*.cls,**/*.trigger,**/*-meta.xml,**/lwc/**,**/aura/**,**/force-app/**,**/sfdx-project.json"
alwaysApply: false
---

# Salesforce Project Context

## Rule layering (shared vs repo-local)

**Shared rules and skills** come from the `salesforce-ddd-skills` repo, installed at user level for each tool (Cursor plugin, Claude Code, Codex, Copilot). They apply to every Salesforce repo without adding files to it.

**Repo-local rules** are optional. A repo adds them in the format its tools read (for example `.cursor/rules/`, `.claude/rules/`, `AGENTS.md` or `CLAUDE.md`). They **add** project-specific facts: the package map, the trigger framework and logger in use, the production org alias, folder layout quirks, integration endpoints, migration notes.

**For the AI:** treat the shared rules as the baseline. Repo-local rules **refine or add** constraints; they must **not** weaken shared rules (deployment policy, governor-limit safety, sharing and DML patterns, API version defaults). When a repo-local rule names a concrete class or framework for a role described here (trigger handler base class, logger, config reader, mock), use the repo-local one. If something is ambiguous or conflicting, apply the **stricter** interpretation.

**Multi-agent / task artifacts:** the playbook and templates (handoffs, task briefs, domain manifests) ship with the `sf-multi-agent` skill. Filled briefs and domain manifests belong in the product repo.

## Discover the project before writing code

Do not guess namespaces, frameworks, or layout. Find them:

1. **Namespace:** `sfdx-project.json → namespace` (empty or absent means unmanaged). Some repos also keep it in `package.json → sfdx.namespace`.
2. **Package dependencies:** `sfdx-project.json → packageDirectories[].dependencies`, and `packageAliases`. Every dependency is a lower layer this package may call.
3. **Source layout:** `sfdx-project.json → packageDirectories[].path`, then list that folder. Common layouts: `force-app/main/default/`, `src/main/` + `src/test/`, or flat `src/classes/`.
4. **Frameworks in use:** search for the trigger handler base class (`extends .*TriggerHandler`), the logger, the config reader, and the test mock. Reuse what is there (see `sf-shared-utilities`).
5. **Domain manifests:** look for `docs/ai/` or `docs/domain/` in the repo (see the `sf-multi-agent` skill). They describe the bounded context and its ubiquitous language.

## Dependency direction

Packages and bounded contexts form a directed acyclic graph:

```
shared utilities → shared libraries → core data → domain packages → org app (unmanaged)
```

- Lower layers never depend on higher layers.
- Two domain packages never depend on each other directly. Share through a lower layer, a published interface, or events (see `ddd-architecture`).
- Add a package dependency only after checking it does not create a cycle.

## API Version

**66.0 is the default for all new Apex classes, triggers, LWC components, and metadata**, so test classes can use `@IsTest(testFor=...)` (see `sf-test-standards`). Existing files may have lower versions. Never use an existing file's API version as a template for new files. A repo-local rule may set a higher default.

## Tooling

- **Salesforce DX / `sf` CLI** for org development
- **Conventional Commits** with semantic-release (or an equivalent) for 2GP package versioning
- **PMD / Salesforce Code Analyzer + Prettier or EditorConfig** for static analysis and formatting
- **CI (for example GitHub Actions)** builds package versions and deploys after merge

## Deployment Policy

**Never suggest, generate, or run any deploy command.**

All deployments, to any sandbox, UAT, or production environment, require:
1. Explicit permission from the team
2. A dedicated pull request with peer code review
3. Approval from a reviewer
4. A merge that triggers the team's CI pipeline

This applies to unmanaged repos and managed package repos alike. Do not generate `sf project deploy`, `sfdx force:source:deploy`, `sf package version create`, or any equivalent command unless the user explicitly asks for it.
