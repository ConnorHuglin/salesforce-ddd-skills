---
name: sf-multi-agent
description: Lightweight multi-agent coordination for Salesforce work - roles, handoffs, task briefs, domain manifests, and context sharding by bounded context. Use when the user is handing off between agents or tools, planning multi-step work, or asks for Planner / Reviewer / Tester style orchestration without a heavy framework.
---

# Multi-agent coordination

Follow the playbook in `references/multi-agent-workflow.md`, next to this file. Templates are in `assets/`.

## When this applies

- Starting substantial work → draft or refine a **task brief** using `assets/task-brief.md`.
- Ending a slice, switching model/tool, or "another agent continues" → write a **handoff** using `assets/handoff.md`.
- Defining recurring domain context → point maintainers at `assets/domain-manifest.example.md` (a filled example is `assets/domain-manifest.billing.reference.md`). The filled manifest lives in the **product** repo, one per bounded context, not in one giant shared file.

## Role framing

Speak in terms of **Planner** (scope, shards, acceptance), **Implementer** (code/docs), **Reviewer** (standards, risk), **Tester** (verification), not "Claude vs Codex" as job titles.

- The **Planner** names the owning bounded context first (see `ddd-architecture`) and loads only that context's manifest.
- The **Reviewer** runs the `sf-code-review` checklist on the diff.
- The **Tester** verifies against the acceptance criteria in the brief, not against the Implementer's summary.

## Output discipline

- Prefer **paths, links, and diffs** over full-file dumps.
- Keep handoff sections **compact**; empty sections may be omitted with a one-line "N/A".
- If shared Salesforce rules conflict with a local shortcut, **the shared rules win** (see the rule layering section of the `sf-project-context` rule).

## End state

If the user asked only for process guidance, end with where artifacts should be **saved** (which repo / path) so work stays discoverable after the chat ends.
