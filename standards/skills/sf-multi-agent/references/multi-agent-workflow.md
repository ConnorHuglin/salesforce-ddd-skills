# Multi-agent workflow (lightweight)

Shared playbook: **process** and **context discipline** live here; **live task state** and **domain detail** live in the product repo (see templates).

## Orchestration

- **Start simple:** use the agents you already have (Claude Code, Cursor, Codex, Copilot) in separate sessions. Avoid a dedicated orchestration service until volume or failure modes justify it.
- **Roles, not models:** assign work by responsibility (Planner, Implementer, Reviewer, Tester), not by model vendor name. Swapping models should not rewrite the process.
- **One writer at a time:** only one Implementer edits a given repo or branch at once. Parallel agents work on separate bounded contexts or separate branches.

## Coordination artifacts (in git)

- **Task brief**: before deep work: goal, scope, pointers to shards, acceptance criteria. Template: `assets/task-brief.md` in this skill.
- **Handoff**: when stopping or switching agent: objective, deltas, files, decisions, questions, next steps, validation. Template: `assets/handoff.md` in this skill.
- **Domain manifest**: one per bounded context, in the **product** repo. Starter: `assets/domain-manifest.example.md`; filled example: `assets/domain-manifest.billing.reference.md`.

## Context tiers

1. **Global**: shared rules and skills from `salesforce-ddd-skills`, installed at user level (baseline).
2. **Domain**: small manifests next to the code they describe (product repo).
3. **Task**: brief + short working notes for the current slice.
4. **Ephemeral**: chat or scratch; **summarise** into a handoff or brief before closing; do not rely on replaying full history.

## Loading context

- Prefer **references** (paths, symbols, ticket links) and **diffs** over pasting whole files.
- A **Planner** step narrows which shard(s) matter before an **Implementer** loads detail.
- **Soft size targets** (keep handoffs readable): aim under ~400–600 words for a typical handoff; manifests under ~500 words per bounded context. Split rather than grow one mega-file.

### Shard selection by task type

Use this table as the Planner's starting point. Load only what is listed; request more shards only if a specific gap appears.

| Task type | Tier 1 (rules / skills) | Tier 2: domain shard | Tier 3: task shard |
|-----------|-------------------|----------------------|---------------------|
| New feature | `ddd-architecture`, `apex-and-trigger-standards`, `soql-dml-safety`, `code-reuse`, `sf-test-standards`, `sf-new-feature` skill | Domain manifest for the owning context | Task brief |
| New bounded context | `ddd-architecture`, `sf-project-context`, `sf-domain-modeling` skill | Manifests of neighbouring contexts | Task brief |
| Bug fix | `sf-debug` skill, `soql-dml-safety` | Domain manifest (if available) | Last handoff or log excerpt |
| LWC component | `lwc-standards`, `apex-and-trigger-standards` (for the controller) | Domain manifest | Task brief |
| Code review | `sf-code-review` skill | Domain manifest (optional, for context) | PR diff only |
| Packaging / release | `sf-package-context`, `sf-packaging` skill | n/a | Commit log since last release |
| Cross-context integration | `ddd-architecture` (context map), `sf-project-context` | Both domain manifests | Task brief with the interface or event contract |
| Test-only changes | `sf-test-standards` | n/a | Class under test + its dependencies |

### Context budget

Keep each agent invocation under these rough limits to avoid context saturation:

| Slot | Target size |
|------|------------|
| Rules (Tier 1) | Only the rules for the files in play (path-scoped rules load automatically) |
| Domain shard (Tier 2) | 1 manifest, ≤ 500 words |
| Task shard (Tier 3) | 1 brief + 1 handoff, ≤ 600 words each |
| Code under discussion | Prefer diffs or excerpts over full files; full file only if < ~150 lines |

If the task does not fit this budget, the Planner splits it into smaller slices rather than loading more context. Bounded contexts are natural split lines.

## Where things live

| Artifact | Repository |
|----------|------------|
| Handoff / task brief templates, this playbook | `salesforce-ddd-skills` (shipped with the `sf-multi-agent` skill) |
| Filled briefs for an active ticket, domain manifests | Product / package repo (or issue tracker + link from the brief) |
