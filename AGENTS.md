# salesforce-ddd-skills maintainer notes

This repo is the single source of truth for a set of domain-driven design rules and skills for Salesforce development. Users install it at user level with `scripts/install.sh`; product repos are never edited.

- Edit only `standards/` (rules, skills) and `docs/`. Never edit generated output in `dist/` or installed copies under `~/.claude`, `~/.codex`, `~/.agents`, `~/.copilot` or `~/.cursor`.
- Keep the standards generic. No company names, internal repo or package names, org identifiers, or proprietary framework APIs. Describe a framework's role and point to `sf-shared-utilities`; teams add their concrete classes in repo-local rules.
- Rule frontmatter is `description`, `globs` (quoted, comma-separated) and `alwaysApply`. Cursor reads these files directly as a plugin, and `scripts/build.sh` converts them for Claude Code, Codex and GitHub Copilot.
- Scope every rule to Salesforce files with `globs`. `alwaysApply: true` is reserved for short safety rules such as `no-production-mutations`, because user-level always-on rules load in every session.
- Refer to other rules and skills by name, never by file path. The files are installed in a different location for each tool.
- Files a skill needs (templates, references) go inside that skill's folder, so they are installed with it.
- Scripts are bash and must run on macOS bash 3.2: no associative arrays, `mapfile` or `${var,,}`.
- Run `scripts/check.sh` before opening a PR.
