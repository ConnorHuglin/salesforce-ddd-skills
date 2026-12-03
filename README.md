# salesforce-ddd-skills

Domain-driven design rules and skills for AI coding agents working on Salesforce. They cover bounded contexts and packages, layering, aggregates and domain events, Apex, triggers, LWC, SOQL/DML safety, tests and 2GP packaging, plus skills for domain modeling, code review, debugging, feature planning, packaging and multi-agent handoffs.

There is one source of truth, [`standards/`](standards/). You install it **at user level** for the tools you use: Cursor, Claude Code, Codex or GitHub Copilot (including in VS Code). Nothing is added to your Salesforce repos, and the rules only load for Salesforce work.

The same standards can drive an automated AI pull request review through [`.github/actions/review-standards`](.github/actions/review-standards/).

---

## Install

Clone the repo once, anywhere:

```bash
git clone https://github.com/ConnorHuglin/salesforce-ddd-skills.git
cd salesforce-ddd-skills
scripts/install.sh
```

`install.sh` detects which of Claude Code, Codex, Cursor and Copilot you have and installs for each one. Pick the tools yourself with `--tools claude,codex,cursor,copilot`.

To update, pull and run the installer again:

```bash
git pull && scripts/install.sh
```

To remove everything the installer added, run `scripts/uninstall.sh`.

The installer copies files; it does not symlink, because Claude Code and Cursor skip symlinks that point outside their own folders. It never overwrites a skill or plugin folder it did not create, unless you pass `--force`.

### What gets installed where

| Tool | Rules | Skills |
|------|-------|--------|
| Claude Code | `~/.claude/rules/sf-ddd/` | `~/.claude/skills/<skill>/` |
| Codex | `~/.codex/sf-ddd/rules/`, plus a marked block in `~/.codex/AGENTS.md` | `~/.agents/skills/<skill>/` |
| Cursor | Plugin `salesforce-ddd` in `~/.cursor/plugins/local/` | Same plugin |
| GitHub Copilot | `~/.copilot/instructions/sf-ddd/*.instructions.md` | `~/.agents/skills/<skill>/` (shared with Codex) |

Your own content in those folders is left alone. In `~/.codex/AGENTS.md` only the block between `<!-- salesforce-ddd:start -->` and `<!-- salesforce-ddd:end -->` is managed. Every location can be overridden with an environment variable; see the header of [`scripts/install.sh`](scripts/install.sh).

### How each tool scopes the rules

- **Claude Code** loads a rule only when it reads or edits a file that matches the rule's `paths:` patterns (for example `**/*.cls`).
- **Cursor** attaches a rule when a file matching its `globs:` is in context.
- **Copilot** applies an instructions file when a file matching its `applyTo:` pattern is involved.
- **Codex** has no path scoping. The `AGENTS.md` block lists each rule with its file patterns and tells the agent to read the rule file before touching matching files. This depends on the agent following the instruction, so it is weaker than the other tools.

One rule is always on in every tool: `no-production-mutations`. It is short and states that it only applies to Salesforce CLI and org work.

### VS Code

In VS Code, the agent harness you pick in chat decides which files load, not the model:

- **Claude Code extension:** reads `~/.claude/rules/` and `~/.claude/skills/`. Install with `--tools claude`.
- **Copilot chat (any model):** reads `~/.copilot/instructions/` and `~/.agents/skills/`. Install with `--tools copilot`.

Installing both is fine; each harness only reads its own folders.

### Cursor: team marketplace instead of local install

This repo is also a Cursor plugin marketplace ([`.cursor-plugin/marketplace.json`](.cursor-plugin/marketplace.json)). A Cursor team admin can import it (or a fork) under **Dashboard → Plugins & MCPs → Team Marketplaces → Import from Repo**, with Auto Refresh on. Developers then install `salesforce-ddd` from **Customize**, and it updates on every push to the tracked branch, with no clone or script needed.

If you use the marketplace plugin, do not also run the local Cursor install, or Cursor loads both copies. List the other tools explicitly, for example `scripts/install.sh --tools claude,copilot`.

---

## What's in the standards

**Rules** ([`standards/rules/`](standards/rules/)):

| Rule | Applies to |
|------|-----------|
| `no-production-mutations` | Always: never change a production org |
| `sf-project-context` | Salesforce source files: rule layering, discovering namespaces and dependencies, dependency direction, API version, deployment policy |
| `ddd-architecture` | Apex and LWC JavaScript: bounded contexts as packages, ubiquitous language, layers, aggregates, value objects, domain events, anti-corruption layers, context map |
| `self-review-before-done` | Salesforce source files: run the `sf-code-review` checklist on your own diff |
| `apex-and-trigger-standards`, `soql-dml-safety`, `sf-shared-utilities` | `*.cls`, `*.trigger` |
| `code-reuse` | Apex and LWC JavaScript |
| `lwc-standards` | `lwc/` |
| `sf-test-standards` | `*Test.cls` |
| `sf-package-context` | Salesforce source under `src/` (2GP packages) |
| `sf-unmanaged-context` | `force-app/` (unmanaged org repos) |

**Skills** ([`standards/skills/`](standards/skills/)):

| Skill | Triggers on |
|-------|------------|
| `sf-domain-modeling` | "bounded context", "context map", "aggregate", "split the org into packages", "design a new domain" |
| `sf-new-feature` | "add feature", "build", "create", "where does this go" |
| `sf-code-review` | "review code", "check quality", "PR review" |
| `sf-debug` | "error", "bug", "not working", "debug", "investigate" |
| `sf-packaging` | "package version", "release", "semantic-release", "bump", "changelog" |
| `sf-multi-agent` | "hand off", "Planner/Reviewer/Tester", "coordinate agents"; includes the playbook and the handoff, task brief and domain manifest templates |

**Docs registry** ([`docs/docs-registry.md`](docs/docs-registry.md)): a list of Salesforce documentation sources, with steps for adding them to Cursor `@Docs`.

### The architecture in one picture

```
Entry points   *TriggerHandler, *Controller, REST resources, Invocables, async jobs
      ↓
Application    *Service          one use case per method; owns the transaction
      ↓
Domain         domain classes    business rules, value objects; no SOQL/DML/callouts
      ↓
Infrastructure *Repository (SOQL/DML per aggregate root), *Gateway (callouts), events

Packages:  shared utilities → shared libraries → core data → domain packages → org app
           (one bounded context per domain package; domain packages never depend on each other)
```

---

## Making it yours

The standards are framework-agnostic. They describe the **roles** a codebase needs (trigger handler base class, logger, config reader, test mock, Id generator) and tell the agent to discover and reuse what your project already has. Two ways to add your team's specifics:

1. **Repo-local rules (recommended).** In each Salesforce repo, add a short rule file (`.claude/rules/`, `.cursor/rules/`, `AGENTS.md` or `CLAUDE.md`) with the facts only that repo knows: the package map and namespaces, the trigger framework and logger classes, the production org alias, folder layout. The shared rules tell the agent that repo-local rules refine them but never weaken them. Example:

   ```markdown
   # Project facts
   - Namespace `acme_bill`; depends on `acme_utl` (utilities) and `acme_core` (core data).
   - Trigger handlers extend `acme_utl.TriggerHandler`; log with `acme_utl.Logger.error(...)`.
   - Config: `acme_utl.Config.get('Key')`; tests set values with `acme_utl.Config.put('Key', 'value')`.
   - Production org alias: `acme-prod`.
   - Domain manifest: `docs/ai/domain-manifest.md`.
   ```

2. **Fork.** Fork this repo, edit `standards/` (for example name your frameworks in `sf-shared-utilities` and your package map in `sf-project-context`), and install from your fork. Pull upstream changes when you want them.

Filled task briefs, handoffs and domain manifests belong in your product repos or issue tracker, not here.

---

## Automated PR review

[`.github/actions/review-standards`](.github/actions/review-standards/) is a composite action that bundles the `sf-code-review` checklist and every rule (each labelled with the files it applies to) into one instructions text, and outputs its sha256. Feed it to whichever AI review step your workflow uses:

```yaml
- id: standards
  uses: ConnorHuglin/salesforce-ddd-skills/.github/actions/review-standards@main
- name: AI review
  uses: your-org/your-ai-review-action@v1
  with:
    instructions: ${{ steps.standards.outputs.instructions }}
```

Pin to a tag or commit SHA instead of `@main` if you want reviews to change only when you choose.

---

## Contributing

1. Edit files in `standards/` only. Rules use this frontmatter:

   ```yaml
   ---
   description: One sentence on what the rule covers and when it applies.
   globs: "**/*.cls,**/*.trigger"
   alwaysApply: false
   ---
   ```

   Keep `globs` quoted and comma-separated. Only set `alwaysApply: true` for short safety rules, because they load in every session, including non-Salesforce work.
2. Keep content generic: no company, product, or internal package names, and no proprietary framework APIs.
3. Run `scripts/check.sh`. It validates frontmatter and skill names, builds the Claude Code, Codex and Copilot outputs, and builds the PR review bundle.
4. Run `scripts/install.sh` to try the change in your own tools.
5. Open a PR. CI runs the same checks plus an install/uninstall test.

How the outputs are produced:

- **Cursor** reads `standards/` directly as a plugin ([`standards/.cursor-plugin/plugin.json`](standards/.cursor-plugin/plugin.json)). Rule frontmatter uses Cursor's field names for this reason.
- **Claude Code, Codex and Copilot** rule files are generated by [`scripts/build.sh`](scripts/build.sh) into the gitignored `dist/`. Generated files are never committed.
- **Skills** are copied as they are. `SKILL.md` is the same format in all four tools.
- **The PR review bundle** is built by [`build-instructions.sh`](.github/actions/review-standards/build-instructions.sh) from the same files.

## License

[MIT](LICENSE)
